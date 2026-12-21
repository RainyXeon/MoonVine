module voice

import libs.ffmpeg.libavcodec
import libs.ffmpeg.libavfilter
import libs.ffmpeg.libavformat
import libs.ffmpeg.libavutil
import libs.ffmpeg.libswresample
import net.websocket
import sync
import time

const opus_sample_rate = 48000
const opus_channels = 2
const opus_frame_samples = 960
const opus_frame_ms = i64(20)
const opus_bitrate = 64000
const fifo_initial_samples = 8192

struct StreamControl {
mut:
	mtx     sync.Mutex
	stopped bool
	paused  bool
}

fn new_stream_control() &StreamControl {
	return &StreamControl{}
}

fn (mut ctrl StreamControl) stop() {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	ctrl.stopped = true
	ctrl.paused = false
}

fn (mut ctrl StreamControl) is_stopped() bool {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	return ctrl.stopped
}

fn (mut ctrl StreamControl) set_paused(p bool) {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	if !ctrl.stopped {
		ctrl.paused = p
	}
}

fn (mut ctrl StreamControl) is_paused() bool {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	return ctrl.paused
}

struct ActiveFilterGraph {
mut:
	fg      libavfilter.AudioFilterGraph
	active  bool
	descr   string
	cur_vol string = '1.0'
	cur_eq  string
}

fn (mut state ActiveFilterGraph) free() {
	if state.active {
		state.fg.free()
		state.active = false
	}
}

// play validates the connection state, stops any active stream, and starts streaming source.
pub fn (mut conn VoiceConnection) play(kind MediaKind, source string) ! {
	if source.trim_space() == '' {
		return error('empty media source')
	}
	if !conn.connected || conn.ws_closed || isnil(conn.ws) || isnil(conn.udp) {
		return error('voice connection is not ready')
	}
	if conn.dave_version > 0 && !conn.dave_ready {
		return error('DAVE encryption is not ready yet')
	}

	if conn.active_ctrl != unsafe { nil } {
		conn.active_ctrl.stop()
	}
	conn.stopped = false
	conn.paused = false
	conn.stream_started = false
	conn.start_media_stream(mut conn.ws, kind, source)
}

// play_url streams audio from a URI media source.
pub fn (mut conn VoiceConnection) play_url(url string) ! {
	conn.play(.uri, url)!
}

// pause pauses the active media stream and clears the speaking indicator.
pub fn (mut conn VoiceConnection) pause() {
	conn.paused = true
	if conn.active_ctrl != unsafe { nil } {
		conn.active_ctrl.set_paused(true)
	}
	if !conn.ws_closed && !isnil(conn.ws) {
		conn.set_speaking(mut conn.ws, 0)
	}
}

// resume resumes a paused media stream and restores the speaking indicator.
pub fn (mut conn VoiceConnection) resume() {
	if conn.stopped || !conn.stream_started {
		return
	}
	conn.paused = false
	if conn.active_ctrl != unsafe { nil } {
		conn.active_ctrl.set_paused(false)
	}
	if !conn.ws_closed && !isnil(conn.ws) {
		conn.set_speaking(mut conn.ws, 1)
	}
}

// stop terminates the active media stream and clears the speaking indicator.
pub fn (mut conn VoiceConnection) stop() {
	conn.stopped = true
	conn.paused = false
	conn.stream_started = false
	if conn.active_ctrl != unsafe { nil } {
		conn.active_ctrl.stop()
		conn.active_ctrl = unsafe { nil }
	}
	if isnil(conn.ws) || conn.ws_closed {
		conn.log_at(.dbg, 'stop(): skipped speaking=0 (ws_closed=${conn.ws_closed})')
		return
	}
	conn.set_speaking(mut conn.ws, 0)
}

// start_media_stream spawns the background decode, filter/resample, Opus encode, and paced UDP send loop.
pub fn (mut conn VoiceConnection) start_media_stream(mut ws websocket.Client, kind MediaKind, source string) {
	if source == '' || conn.stream_started {
		return
	}
	conn.stream_started = true
	conn.stopped = false
	conn.paused = false

	mut ctrl := new_stream_control()
	conn.active_ctrl = ctrl

	conn.set_speaking(mut ws, 1)
	conn.log_at(.info, 'spawning single stream loop for kind=${kind}')
	conn.emit(.stream_started, '')

	spawn fn [mut conn, mut ws, ctrl, kind, source] () {
		conn.run_media_stream(mut ws, ctrl, kind, source)
	}()
}

fn (mut conn VoiceConnection) run_media_stream(mut ws websocket.Client, ctrl &StreamControl, kind MediaKind, source string) {
	origin_ms := time.now().unix_milli()
	mut sent_frames := i64(0)
	mut exit_reason := 'init_return'
	mut filter_state := ActiveFilterGraph{}

	defer {
		ctrl.stop()
		if conn.filter_ctrl != unsafe { nil } {
			conn.filter_ctrl.set_active_graph(filter_state.descr, false)
		}
		conn.log_at(.info, 'stream loop exit reason=${exit_reason} sent=${sent_frames}')
		conn.set_speaking(mut ws, 0)
		conn.stream_started = false
		if conn.active_ctrl == ctrl {
			conn.active_ctrl = unsafe { nil }
		}
		match exit_reason {
			'eof' { conn.emit(.stream_eof, '') }
			'stopped', 'send_stopped' {}
			else { conn.emit(.stream_error, exit_reason) }
		}
	}

	should_stop := fn [conn, ctrl] () bool {
		return conn.stopped || ctrl.is_stopped() || conn.ws_closed || isnil(conn.udp)
	}

	input := resolve_ffmpeg_input(kind, source) or {
		exit_reason = 'invalid_source'
		conn.log_at(.err, 'invalid ${kind} source: ${err}')
		return
	}

	mut fmt := libavformat.open_input(input) or {
		exit_reason = 'open_input_err'
		conn.log_at(.err, 'ffmpeg open_input failed for ${kind}: ${err}')
		return
	}
	defer { fmt.close() }

	stream_info := fmt.find_best_audio_stream() or {
		exit_reason = 'no_audio_stream'
		return
	}
	par := fmt.stream_codecpar(stream_info.stream_index) or {
		exit_reason = 'missing_codecpar'
		return
	}
	decoder := libavcodec.find_decoder(stream_info.codec_id) or {
		exit_reason = 'decoder_not_found'
		return
	}
	mut dec := libavcodec.new_codec_context(decoder) or {
		exit_reason = 'codec_ctx_err'
		return
	}
	defer { dec.free() }
	dec.apply_parameters(par) or {
		exit_reason = 'apply_params_err'
		return
	}
	dec.open(decoder) or {
		exit_reason = 'decoder_open_err'
		return
	}

	if dec.ptr == unsafe { nil } {
		exit_reason = 'nil_decoder_ptr'
		return
	}
	src_ch, src_rate, src_fmt := resolve_audio_params(&dec, stream_info) or {
		exit_reason = 'invalid_sample_fmt'
		return
	}

	init_vol, init_eq := conn.read_initial_filters()
	init_descr := build_voice_filter_descr(init_vol, init_eq)
	filter_state.cur_vol = init_vol
	filter_state.cur_eq = init_eq
	filter_state.descr = init_descr
	filter_state.fg = new_voice_filter_graph(src_rate, src_fmt, src_ch, init_descr) or {
		conn.log_at(.warn, 'filter graph init failed, falling back to swr: ${err}')
		libavfilter.AudioFilterGraph{}
	}
	filter_state.active = filter_state.fg.graph != unsafe { nil }
	if conn.filter_ctrl != unsafe { nil } {
		conn.filter_ctrl.set_active_graph(init_descr, filter_state.active)
	}
	defer {
		filter_state.free()
	}

	mut filt_frame := libavutil.new_frame() or {
		exit_reason = 'filt_frame_err'
		return
	}
	defer { filt_frame.free() }

	mut swr := libswresample.new_resampler(opus_channels, .s16, opus_sample_rate, src_ch, src_fmt, src_rate) or {
		exit_reason = 'resampler_err'
		return
	}
	defer { swr.free() }

	mut enc := libavcodec.new_opus_encoder(opus_bitrate) or {
		exit_reason = 'opus_enc_err'
		return
	}
	defer { enc.free() }

	mut fifo := libavutil.new_audio_fifo(.s16, opus_channels, fifo_initial_samples) or {
		exit_reason = 'fifo_err'
		return
	}
	defer { fifo.free() }

	mut in_pkt := libavcodec.new_packet() or {
		exit_reason = 'in_pkt_err'
		return
	}
	defer { in_pkt.free() }
	mut out_pkt := libavcodec.new_packet() or {
		exit_reason = 'out_pkt_err'
		return
	}
	defer { out_pkt.free() }
	mut dec_frame := libavutil.new_frame() or {
		exit_reason = 'dec_frame_err'
		return
	}
	defer { dec_frame.free() }

	mut next_pts := i64(0)
	mut base_ms := origin_ms
	exit_reason = 'eof'

	send_paced := fn [mut conn, ctrl, mut base_ms, mut sent_frames] (opus_bytes []u8) bool {
		if conn.stopped || ctrl.is_stopped() || conn.ws_closed || isnil(conn.udp) {
			return false
		}
		conn.send_opus_frame(opus_bytes) or {
			conn.log_at(.err, 'send_opus_frame failed: ${err}')
			ctrl.stop()
			return false
		}
		sent_frames++
		if sent_frames == 1 || sent_frames % 250 == 0 {
			conn.log_at(.dbg, 'streamed ${sent_frames} Opus frames')
		}
		target_ms := base_ms + (sent_frames * opus_frame_ms)
		sleep_ms := target_ms - time.now().unix_milli()
		if sleep_ms > 0 {
			time.sleep(sleep_ms * time.millisecond)
		}
		return true
	}

	drain_fifo_to_opus := fn [should_stop, mut fifo, mut enc, mut out_pkt, mut next_pts, send_paced, mut exit_reason] () bool {
		for fifo.size() >= opus_frame_samples {
			if should_stop() {
				exit_reason = 'stopped'
				return false
			}
			ok, updated_pts := encode_fifo_frame(mut fifo, mut enc, next_pts)
			next_pts = updated_pts
			if !ok {
				return true
			}
			if !drain_encoded_packets(mut enc, mut out_pkt, send_paced) {
				exit_reason = 'send_stopped'
				return false
			}
		}
		return true
	}

	for {
		if should_stop() {
			exit_reason = 'stopped'
			break
		}
		if conn.paused || ctrl.is_paused() {
			time.sleep(opus_frame_ms * time.millisecond)
			base_ms = time.now().unix_milli() - (sent_frames * opus_frame_ms)
			continue
		}

		conn.apply_live_filter_update(mut filter_state, src_rate, src_fmt, src_ch)

		more := fmt.read_packet(mut in_pkt) or {
			exit_reason = 'read_packet_err'
			conn.log_at(.warn, 'read_packet error on stream: ${err}')
			break
		}
		if !more {
			break
		}
		if in_pkt.stream_index() != stream_info.stream_index {
			continue
		}

		dec.send_packet(&in_pkt) or { continue }
		for {
			if should_stop() {
				exit_reason = 'stopped'
				break
			}
			got_frame := dec.receive_frame(mut dec_frame) or { break }
			if !got_frame {
				break
			}

			if filter_state.active {
				filter_state.fg.push_frame(&dec_frame) or { continue }
				drain_filter_graph(mut filter_state.fg, mut filt_frame, mut fifo)
			} else {
				resample_to_fifo(mut swr, &dec_frame, mut fifo)
			}

			if !drain_fifo_to_opus() {
				break
			}
		}
		if exit_reason == 'stopped' || exit_reason == 'send_stopped' {
			break
		}
	}

	if exit_reason != 'stopped' && exit_reason != 'send_stopped' {
		if filter_state.active {
			filter_state.fg.flush() or {}
			drain_filter_graph(mut filter_state.fg, mut filt_frame, mut fifo)
		}
		_ = drain_fifo_to_opus()
		enc.send_frame(&libavutil.Frame{}) or {}
		_ = drain_encoded_packets(mut enc, mut out_pkt, send_paced)
	}
}

fn resolve_audio_params(dec &libavcodec.CodecContext, stream_info libavformat.AudioStreamInfo) !(int, int, libavutil.AVSampleFormat) {
	mut src_ch := dec.channels()
	if src_ch <= 0 {
		src_ch = if stream_info.channels > 0 { stream_info.channels } else { opus_channels }
	}
	mut src_rate := dec.sample_rate()
	if src_rate <= 0 {
		src_rate = if stream_info.sample_rate > 0 {
			stream_info.sample_rate
		} else {
			opus_sample_rate
		}
	}
	src_fmt := dec.sample_fmt()
	if int(src_fmt) < 0 {
		return error('invalid sample format')
	}
	return src_ch, src_rate, src_fmt
}

fn (conn &VoiceConnection) read_initial_filters() (string, string) {
	mut cur_vol := '1.0'
	mut cur_eq := ''
	if conn.filter_ctrl != unsafe { nil } {
		_, v0, _, eq0 := conn.filter_ctrl.take_pending()
		if v0.trim_space() != '' {
			cur_vol = v0.trim_space()
		}
		cur_eq = eq0.trim_space()
	}
	return cur_vol, cur_eq
}

fn (mut conn VoiceConnection) apply_live_filter_update(mut state ActiveFilterGraph, src_rate int, src_fmt libavutil.AVSampleFormat, src_ch int) {
	if conn.filter_ctrl == unsafe { nil } {
		return
	}
	vol_dirty, vol_expr, eq_dirty, eq_expr := conn.filter_ctrl.take_pending()
	if !vol_dirty && !eq_dirty {
		return
	}
	if vol_dirty && vol_expr.trim_space() != '' {
		state.cur_vol = vol_expr.trim_space()
	}
	if eq_dirty {
		state.cur_eq = eq_expr.trim_space()
	}

	descr := build_voice_filter_descr(state.cur_vol, state.cur_eq)
	mut next_fg := new_voice_filter_graph(src_rate, src_fmt, src_ch, descr) or {
		conn.log_at(.warn, 'live filter rebuild failed (${descr}): ${err}')
		libavfilter.AudioFilterGraph{}
	}
	if next_fg.graph != unsafe { nil } {
		if state.active {
			state.fg.flush() or {}
			state.fg.free()
		}
		state.fg = next_fg
		state.active = true
		state.descr = descr
		if conn.filter_ctrl != unsafe { nil } {
			conn.filter_ctrl.set_active_graph(descr, true)
		}
		conn.log_at(.dbg, 'applied live filter graph: ${descr}')
	} else {
		next_fg.free()
	}
}

fn write_frame_to_fifo(mut fifo libavutil.AudioFifo, frame &libavutil.Frame, nb_samples int) {
	if nb_samples <= 0 {
		return
	}
	in_planes := [frame.data(0)]
	fifo.write(&voidptr(in_planes.data), nb_samples) or {}
}

fn drain_filter_graph(mut fg libavfilter.AudioFilterGraph, mut filt_frame libavutil.Frame, mut fifo libavutil.AudioFifo) {
	for {
		got := fg.pull_frame(mut filt_frame) or { break }
		if !got {
			break
		}
		write_frame_to_fifo(mut fifo, &filt_frame, filt_frame.nb_samples())
	}
}

fn resample_to_fifo(mut swr libswresample.Resampler, dec_frame &libavutil.Frame, mut fifo libavutil.AudioFifo) {
	nb := dec_frame.nb_samples()
	if nb <= 0 {
		return
	}
	cap := swr.out_samples(nb) or { 4096 }
	mut resamp := libavutil.new_audio_frame(cap, opus_sample_rate, .s16, opus_channels) or { return }
	resamp.make_writable() or {
		resamp.free()
		return
	}
	written := swr.convert(mut resamp, dec_frame) or {
		resamp.free()
		return
	}
	write_frame_to_fifo(mut fifo, &resamp, written)
	resamp.free()
}

fn encode_fifo_frame(mut fifo libavutil.AudioFifo, mut enc libavcodec.CodecContext, next_pts i64) (bool, i64) {
	mut opus_in := libavutil.new_audio_frame(opus_frame_samples, opus_sample_rate, .s16, opus_channels) or {
		return false, next_pts
	}
	defer { opus_in.free() }
	opus_in.make_writable() or { return false, next_pts }
	out_planes := [opus_in.data(0)]
	fifo.read(&voidptr(out_planes.data), opus_frame_samples) or { return false, next_pts }
	opus_in.set_pts(next_pts)
	updated_pts := next_pts + opus_frame_samples
	enc.send_frame(&opus_in) or { return false, updated_pts }
	return true, updated_pts
}
