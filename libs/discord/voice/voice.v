module voice

import crypto.aes
import json2
import libs.discord.dave
import libs.ffmpeg.libavcodec
import libs.ffmpeg.libavfilter
import libs.ffmpeg.libavformat
import libs.ffmpeg.libavutil
import libs.ffmpeg.libswresample
import net
import net.websocket
import time
import x.crypto.chacha20
import x.crypto.chacha20poly1305

pub enum VoiceEventKind {
	ready
	disconnected
	stream_eof
	stream_error
}

pub struct VoiceEvent {
pub:
	kind       VoiceEventKind
	guild_id   string
	channel_id string
	ssrc       u32
	error      string
}

pub type VoiceEventHandler = fn (VoiceEvent)

pub struct VoiceConnection {
pub:
	cfg    VoiceConfig
	ws_url string
pub mut:
	on_log         ?VoiceLogHandler
	guild_id       string
	channel_id     string
	user_id        string
	ssrc           u32
	transport_mode string
	secret_key     []u8
	dave_version   u16
	dave_ready     bool
	connected      bool
	on_event       ?VoiceEventHandler
mut:
	closed               bool
	filter_ctrl          &AudioFilterState = unsafe { nil }
	ws                   &websocket.Client = unsafe { nil }
	udp                  &net.UdpConn      = unsafe { nil }
	gcm                  ?&aes.AesGcm
	session              dave.Session
	encryptor            dave.Encryptor
	last_seq             int = -1
	hb_interval          int = 15000
	started_at           i64
	ready_signal         chan bool
	dave_activated       bool
	stream_started       bool
	paused               bool
	stopped              bool
	ws_closed            bool
	challenge_timeout_ms i64            = 5000
	active_ctrl          &StreamControl = unsafe { nil }
	rtp_seq              u16
	rtp_timestamp        u32
	nonce_counter        u32
	debug                bool
}

pub fn new_voice_connection(cfg VoiceConfig) !&VoiceConnection {
	dave.silence_logs()
	session := dave.new_session()!
	encryptor := dave.new_encryptor()
	ws_url := build_ws_url(cfg.endpoint)

	mut conn := &VoiceConnection{
		guild_id:     cfg.guild_id
		channel_id:   cfg.channel_id
		user_id:      cfg.user_id
		session:      session
		encryptor:    encryptor
		ws_url:       ws_url
		started_at:   time.now().unix_milli()
		ready_signal: chan bool{cap: 1}
		filter_ctrl:  new_audio_filter_state()
		cfg:          cfg
	}

	ws := websocket.new_client(ws_url)!
	conn.ws = ws
	return conn
}

fn (conn &VoiceConnection) emit(kind VoiceEventKind, err_msg string) {
	if cb := conn.on_event {
		cb(VoiceEvent{
			kind:       kind
			guild_id:   conn.guild_id
			channel_id: conn.channel_id
			ssrc:       conn.ssrc
			error:      err_msg
		})
	}
}

pub fn (mut conn VoiceConnection) connect() ! {
	if isnil(conn.ws) {
		return error('WEBSOCKET_IS_NOT_INITIALIZED_YET')
	}
	cfg := conn.cfg
	mut ws := conn.ws

	mut closed_signal := chan string{cap: 1}
	notify_closed := fn [mut closed_signal] (reason string) {
		select {
			closed_signal <- reason {
			}
			else {
			}
		}
	}

	ws.on_close(fn [mut conn, notify_closed] (mut client websocket.Client, code int, reason string) ! {
		conn.ws_closed = true
		state := rlock client.client_state {
			client.client_state
		}
		msg := 'ws closed code=${code} reason="${reason}" state=${state} last_seq=${conn.last_seq}'
		conn.log_at(.warn, msg)
		notify_closed(msg)
	})

	ws.on_error(fn [mut conn] (mut client websocket.Client, err string) ! {
		state := rlock client.client_state {
			client.client_state
		}
		conn.log_at(.err, 'ws error callback: "${err}" state=${state} last_seq=${conn.last_seq}')
	})

	ws.on_message(fn [mut conn, cfg] (mut client websocket.Client, msg &websocket.Message) ! {
		match msg.opcode {
			.binary_frame { conn.handle_binary(mut client, msg.payload, cfg.initial_user_ids)! }
			.text_frame { conn.handle_text(mut client, msg.payload.bytestr(), cfg)! }
			else { conn.log_at(.dbg, '<- ws opcode=${msg.opcode} len=${msg.payload.len}') }
		}
	})

	conn.log_at(.info, 'connecting to ${conn.ws_url}')
	ws.connect()!

	spawn fn [mut ws, mut conn, notify_closed] () {
		ws.listen() or {
			conn.ws_closed = true
			state := rlock ws.client_state {
				ws.client_state
			}
			msg := 'ws.listen() failed: "${err}" state=${state} last_seq=${conn.last_seq}'
			conn.log_at(.err, msg)
			notify_closed(msg)
		}
	}()

	select {
		_ := <-conn.ready_signal {
			conn.log_at(.info, 'voice ready')
			return
		}
		reason := <-closed_signal {
			conn.close()
			return error('voice socket closed before ready: ${reason}')
		}
	}
	return error('unreachable')
}

pub fn (mut conn VoiceConnection) set_volume(expr string) {
	if conn.filter_ctrl == unsafe { nil } {
		conn.filter_ctrl = new_audio_filter_state()
	}
	conn.filter_ctrl.set_volume(expr)
}

pub fn (mut conn VoiceConnection) set_eq(expr string) {
	if conn.filter_ctrl == unsafe { nil } {
		conn.filter_ctrl = new_audio_filter_state()
	}
	conn.filter_ctrl.set_eq(expr)
}

pub fn (mut conn VoiceConnection) clear_eq() {
	if conn.filter_ctrl == unsafe { nil } {
		conn.filter_ctrl = new_audio_filter_state()
	}
	conn.filter_ctrl.clear_eq()
}

pub fn (mut conn VoiceConnection) clear_filters() {
	if conn.filter_ctrl == unsafe { nil } {
		conn.filter_ctrl = new_audio_filter_state()
	}
	conn.filter_ctrl.clear_filters()
}

pub fn (mut conn VoiceConnection) active_filter_descr() (string, bool) {
	if conn.filter_ctrl == unsafe { nil } {
		return '', false
	}
	return conn.filter_ctrl.filter_status()
}

pub fn (mut conn VoiceConnection) send_binary_op(mut ws websocket.Client, op u8, payload []u8) ! {
	mut frame := []u8{cap: 1 + payload.len}
	frame << op
	frame << payload
	conn.log_at(.dbg, '-> binary op=${op} len=${frame.len}')
	ws.write(frame, .binary_frame)!
}

pub fn (mut conn VoiceConnection) refresh_transport_cipher() {
	conn.gcm = none
	if conn.transport_mode == 'aead_aes256_gcm_rtpsize' && conn.secret_key.len == 32 {
		gcm := aes.new_aes_gcm(conn.secret_key) or {
			conn.log_at(.err, 'failed to initialize AES-GCM cipher: ${err}')
			return
		}
		conn.gcm = gcm
	}
}

pub fn (mut conn VoiceConnection) send_ack(mut ws websocket.Client, transition_id u16) {
	payload := json_transition_ack(transition_id)
	conn.log_at(.dbg, '-> op 23 ack transition=${transition_id}')
	ws.write_string(payload) or {
		conn.log_at(.err, 'op 23 ack write failed (transition=${transition_id}): ${err}')
	}
}

pub fn (mut conn VoiceConnection) seal_transport_packet(rtp_header []u8, payload []u8) ![]u8 {
	if conn.secret_key.len != 32 {
		return error('missing 32-byte transport secret_key (len=${conn.secret_key.len})')
	}

	conn.nonce_counter++
	n4 := conn.nonce_counter
	nonce4 := [u8(n4 >> 24), u8((n4 >> 16) & 0xff), u8((n4 >> 8) & 0xff), u8(n4 & 0xff)]

	mut sealed := []u8{}
	match conn.transport_mode {
		'aead_aes256_gcm_rtpsize' {
			mut nonce12 := []u8{len: aes.gcm_nonce_size, init: 0}
			for i in 0 .. 4 {
				nonce12[i] = nonce4[i]
			}
			if mut gcm := conn.gcm {
				sealed = gcm.encrypt(payload, nonce12, rtp_header)!
			} else {
				mut gcm := aes.new_aes_gcm(conn.secret_key)!
				conn.gcm = gcm
				sealed = gcm.encrypt(payload, nonce12, rtp_header)!
			}
		}
		'aead_xchacha20_poly1305_rtpsize' {
			mut nonce24 := []u8{len: chacha20poly1305.x_nonce_size, init: 0}
			for i in 0 .. 4 {
				nonce24[i] = nonce4[i]
			}
			sealed = chacha20poly1305.encrypt(payload, conn.secret_key, nonce24, rtp_header, chacha20.Options{})!
		}
		else {
			return error('unsupported transport mode: ${conn.transport_mode}')
		}
	}

	mut pkt := []u8{cap: rtp_header.len + sealed.len + nonce4.len}
	pkt << rtp_header
	pkt << sealed
	pkt << nonce4
	return pkt
}

pub fn (mut conn VoiceConnection) send_opus_frame(opus_frame []u8) ! {
	if isnil(conn.udp) {
		return error('UDP socket is nil')
	}
	seq := conn.rtp_seq
	ts := conn.rtp_timestamp
	conn.rtp_seq++
	conn.rtp_timestamp += 960

	rtp_header := build_rtp_header(seq, ts, conn.ssrc)

	mut payload := opus_frame.clone()
	if conn.dave_version > 0 && conn.dave_ready {
		mut encrypted := []u8{len: opus_frame.len + 256}
		n := conn.encryptor.encrypt(dave.MediaType.audio, conn.ssrc, opus_frame, mut &encrypted) or {
			return error('DAVE encrypt failed: ${err}')
		}
		payload = encrypted[..n].clone()
	}

	pkt := conn.seal_transport_packet(rtp_header, payload)!
	conn.udp.write(pkt)!
}

pub fn (mut conn VoiceConnection) set_speaking(mut ws websocket.Client, speaking int) {
	if conn.ws_closed {
		return
	}
	payload := json_speaking(speaking, 0, conn.ssrc)
	conn.log_at(.dbg, '-> op 5 speaking=${speaking}')
	ws.write_string(payload) or {
		conn.log_at(.err, 'op 5 speaking=${speaking} write failed: ${err}')
	}
}

pub fn (mut conn VoiceConnection) close() {
	if conn.closed {
		return
	}
	conn.closed = true
	conn.stopped = true
	conn.connected = false
	conn.ws_closed = true
	conn.log_at(.warn, 'close() called')
	if conn.active_ctrl != unsafe { nil } {
		conn.active_ctrl.stop()
	}
	if !isnil(conn.ws) {
		conn.ws.close(1000, 'closing connection') or {}
	}
	if !isnil(conn.udp) {
		conn.udp.close() or {}
	}
}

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

pub fn (mut conn VoiceConnection) play_url(url string) ! {
	conn.play(.uri, url)!
}

pub fn (mut conn VoiceConnection) pause() {
	conn.paused = true
	if conn.active_ctrl != unsafe { nil } {
		conn.active_ctrl.set_paused(true)
	}
	if !conn.ws_closed && !isnil(conn.ws) {
		conn.set_speaking(mut conn.ws, 0)
	}
}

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

	spawn fn [mut conn, mut ws, ctrl, kind, source] () {
		frame_ms := i64(20)
		origin_ms := time.now().unix_milli()
		mut sent_frames := i64(0)
		mut exit_reason := 'init_return'
		mut active_descr := ''

		defer {
			ctrl.stop()
			if conn.filter_ctrl != unsafe { nil } {
				conn.filter_ctrl.set_active_graph(active_descr, false)
			}
			conn.log_at(.info, 'stream loop exit reason=${exit_reason} sent=${sent_frames}')
			conn.set_speaking(mut ws, 0)
			conn.stream_started = false
			if conn.active_ctrl == ctrl {
				conn.active_ctrl = unsafe { nil }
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
		mut dec_ctx := unsafe { &C.AVCodecContext(dec.ptr) }
		mut src_ch := unsafe { C.vff_codec_ctx_channels(dec_ctx) }
		if src_ch <= 0 {
			src_ch = if stream_info.channels > 0 { stream_info.channels } else { 2 }
		}
		mut src_rate := unsafe { C.vff_codec_ctx_sample_rate(dec_ctx) }
		if src_rate <= 0 {
			src_rate = if stream_info.sample_rate > 0 { stream_info.sample_rate } else { 48000 }
		}
		src_fmt := unsafe { C.vff_codec_ctx_sample_fmt(dec_ctx) }
		if int(src_fmt) < 0 {
			exit_reason = 'invalid_sample_fmt'
			return
		}

		mut cur_vol := '1.0'
		mut cur_eq := ''
		if conn.filter_ctrl != unsafe { nil } {
			_, v0, _, eq0 := conn.filter_ctrl.take_pending()
			if v0.trim_space() != '' {
				cur_vol = v0.trim_space()
			}
			cur_eq = eq0.trim_space()
		}

		init_descr := build_voice_filter_descr(cur_vol, cur_eq)
		active_descr = init_descr
		mut fg_active := false
		mut fg := new_voice_filter_graph(src_rate, src_fmt, src_ch, init_descr) or {
			conn.log_at(.warn, 'filter graph init failed, falling back to swr: ${err}')
			libavfilter.AudioFilterGraph{}
		}
		if fg.graph != unsafe { nil } {
			fg_active = true
		}
		if conn.filter_ctrl != unsafe { nil } {
			conn.filter_ctrl.set_active_graph(init_descr, fg_active)
		}
		defer {
			if fg_active {
				fg.free()
			}
		}

		mut filt_frame := libavutil.new_frame() or {
			exit_reason = 'filt_frame_err'
			return
		}
		defer { filt_frame.free() }

		mut swr := libswresample.new_resampler(2, .s16, 48000, src_ch, src_fmt, src_rate) or {
			exit_reason = 'resampler_err'
			return
		}
		defer { swr.free() }

		mut enc := libavcodec.new_opus_encoder(64000) or {
			exit_reason = 'opus_enc_err'
			return
		}
		defer { enc.free() }

		mut fifo := libavutil.new_audio_fifo(.s16, 2, 8192) or {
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

		send_paced := fn [mut conn, ctrl, frame_ms, mut base_ms, mut sent_frames] (opus_bytes []u8) bool {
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
			target_ms := base_ms + (sent_frames * frame_ms)
			sleep_ms := target_ms - time.now().unix_milli()
			if sleep_ms > 0 {
				time.sleep(sleep_ms * time.millisecond)
			}
			return true
		}

		drain_fifo_to_opus := fn [should_stop, mut fifo, mut enc, mut out_pkt, mut next_pts, send_paced, mut exit_reason] () bool {
			for fifo.size() >= 960 {
				if should_stop() {
					exit_reason = 'stopped'
					return false
				}
				mut opus_in := libavutil.new_audio_frame(960, 48000, .s16, 2) or { return true }
				opus_in.make_writable() or {
					opus_in.free()
					return true
				}
				out_planes := [opus_in.data(0)]
				fifo.read(&voidptr(out_planes.data), 960) or {
					opus_in.free()
					return true
				}
				opus_in.set_pts(next_pts)
				next_pts += 960
				enc.send_frame(&opus_in) or {
					opus_in.free()
					return true
				}
				opus_in.free()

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
				time.sleep(20 * time.millisecond)
				base_ms = time.now().unix_milli() - (sent_frames * frame_ms)
				continue
			}

			if conn.filter_ctrl != unsafe { nil } {
				vol_dirty, vol_expr, eq_dirty, eq_expr := conn.filter_ctrl.take_pending()
				if vol_dirty || eq_dirty {
					if vol_dirty && vol_expr.trim_space() != '' {
						cur_vol = vol_expr.trim_space()
					}
					if eq_dirty {
						cur_eq = eq_expr.trim_space()
					}
					descr := build_voice_filter_descr(cur_vol, cur_eq)
					mut next_fg := new_voice_filter_graph(src_rate, src_fmt, src_ch, descr) or {
						conn.log_at(.warn, 'live filter rebuild failed (${descr}): ${err}')
						libavfilter.AudioFilterGraph{}
					}
					if next_fg.graph != unsafe { nil } {
						if fg_active {
							fg.flush() or {}
							fg.free()
						}
						fg = next_fg
						fg_active = true
						active_descr = descr
						if conn.filter_ctrl != unsafe { nil } {
							conn.filter_ctrl.set_active_graph(descr, true)
						}
						conn.log_at(.dbg, 'applied live filter graph: ${descr}')
					} else {
						next_fg.free()
					}
				}
			}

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

				if fg_active {
					fg.push_frame(&dec_frame) or { continue }
					for {
						got := fg.pull_frame(mut filt_frame) or { break }
						if !got {
							break
						}
						nb_out := filt_frame.nb_samples()
						if nb_out > 0 {
							in_planes := [filt_frame.data(0)]
							fifo.write(&voidptr(in_planes.data), nb_out) or {}
						}
					}
				} else {
					nb := dec_frame.nb_samples()
					if nb <= 0 {
						continue
					}
					cap := swr.out_samples(nb) or { 4096 }
					mut resamp := libavutil.new_audio_frame(cap, 48000, .s16, 2) or { continue }
					resamp.make_writable() or {
						resamp.free()
						continue
					}
					written := swr.convert(mut resamp, &dec_frame) or {
						resamp.free()
						continue
					}
					if written > 0 {
						in_planes := [resamp.data(0)]
						fifo.write(&voidptr(in_planes.data), written) or {}
					}
					resamp.free()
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
			if fg_active {
				fg.flush() or {}
				for {
					got := fg.pull_frame(mut filt_frame) or { break }
					if !got {
						break
					}
					nb_out := filt_frame.nb_samples()
					if nb_out > 0 {
						in_planes := [filt_frame.data(0)]
						fifo.write(&voidptr(in_planes.data), nb_out) or {}
					}
				}
			}
			_ = drain_fifo_to_opus()
			enc.send_frame(&libavutil.Frame{}) or {}
			_ = drain_encoded_packets(mut enc, mut out_pkt, send_paced)
		}
	}()
}

pub fn (mut conn VoiceConnection) reset_mls(mut ws websocket.Client, version u16, initial_users []string) ! {
	conn.dave_activated = false
	conn.session.init(version, conn.channel_id.u64(), conn.user_id)
	conn.session.add_recognized_user(conn.user_id)
	for uid in initial_users {
		conn.session.add_recognized_user(uid)
	}
	key_pkg := conn.session.get_marshalled_key_package()
	conn.log_at(.info, '-> op 26 MLS key package (${key_pkg.len} bytes, v=${version})')
	conn.send_binary_op(mut ws, 26, key_pkg)!
}

pub fn (mut conn VoiceConnection) recover_invalid_group(mut ws websocket.Client, transition_id u16, initial_users []string, reason string) {
	conn.log_at(.warn, 'invalid MLS group (${reason}); sending op 31 and resetting')
	mut body := []u8{len: 2}
	body[0] = u8(transition_id >> 8)
	body[1] = u8(transition_id & 0xff)
	conn.send_binary_op(mut ws, 31, body) or {
		conn.log_at(.err, 'op 31 write failed: ${err}')
	}

	version := if conn.dave_version > 0 { conn.dave_version } else { u16(1) }
	conn.reset_mls(mut ws, version, initial_users) or {
		conn.log_at(.err, 'MLS reset failed: ${err}')
	}
}

pub fn (mut conn VoiceConnection) mark_ready() {
	conn.connected = true
	select {
		conn.ready_signal <- true {
		}
		else {
		}
	}
}

pub fn (mut conn VoiceConnection) activate_dave_epoch(mut ws websocket.Client, source string, transition_id u16) {
	if conn.dave_activated {
		conn.log_at(.dbg, 'MLS epoch already active (${source}, transition=${transition_id})')
		return
	}
	ratchet := conn.session.get_key_ratchet(conn.user_id)
	conn.encryptor.set_key_ratchet(ratchet)
	conn.encryptor.assign_ssrc(conn.ssrc, .opus)
	conn.dave_activated = true
	conn.dave_ready = true
	conn.log_at(.info, 'DAVE ratchet active via ${source} (transition=${transition_id}, ssrc=${conn.ssrc})')
	conn.mark_ready()
	conn.emit(.ready, '')
}

pub fn (mut conn VoiceConnection) handle_binary(mut ws websocket.Client, payload []u8, initial_users []string) ! {
	if payload.len < 3 {
		return
	}
	conn.last_seq = (int(payload[0]) << 8) | int(payload[1])
	op := payload[2]
	body := payload[3..]

	match op {
		25 {
			conn.log_at(.dbg, '<- op 25 external sender (${body.len} bytes)')
			conn.session.set_external_sender(body)
		}
		27 {
			conn.log_at(.dbg, '<- op 27 proposals (${body.len} bytes)')
			commit_welcome := conn.session.process_proposals(body)
			if commit_welcome.len > 0 {
				conn.log_at(.info, '-> op 28 commit/welcome (${commit_welcome.len} bytes)')
				conn.send_binary_op(mut ws, 28, commit_welcome)!
			}
		}
		29 {
			if body.len < 2 {
				return
			}
			transition_id := (u16(body[0]) << 8) | u16(body[1])
			conn.log_at(.info, '<- op 29 commit (transition=${transition_id})')
			conn.session.process_commit(body[2..]) or {
				conn.recover_invalid_group(mut ws, transition_id, initial_users, 'commit: ${err}')
				return
			}
			conn.send_ack(mut ws, transition_id)
			conn.activate_dave_epoch(mut ws, 'op 29 commit', transition_id)
		}
		30 {
			if body.len < 2 {
				return
			}
			transition_id := (u16(body[0]) << 8) | u16(body[1])
			conn.log_at(.info, '<- op 30 welcome (transition=${transition_id})')
			conn.session.process_welcome(body[2..]) or {
				conn.recover_invalid_group(mut ws, transition_id, initial_users, 'welcome: ${err}')
				return
			}
			conn.send_ack(mut ws, transition_id)
			conn.activate_dave_epoch(mut ws, 'op 30 welcome', transition_id)
		}
		else {
			conn.log_at(.dbg, '<- unhandled binary op=${op} (${body.len} bytes)')
		}
	}
}

pub fn (mut conn VoiceConnection) handle_text(mut ws websocket.Client, raw string, cfg VoiceConfig) ! {
	conn.log_at(.dbg, '<- text ${raw}')
	env := json2.decode[Envelope](raw) or {
		conn.log_at(.warn, 'non-JSON frame: ${raw}')
		return
	}

	match env.op {
		2 {
			msg := json2.decode[ReadyMessage](raw)!
			conn.ssrc = msg.d.ssrc
			conn.transport_mode = pick_mode(msg.d.modes)
			conn.log_at(.info, '<- op 2 ready (ssrc=${conn.ssrc}, mode=${conn.transport_mode})')

			mut udp := net.dial_udp('${msg.d.ip}:${msg.d.port}')!
			conn.udp = udp
			ext_ip, ext_port := discover_udp_endpoint(mut udp, conn.ssrc)!
			conn.log_at(.info, '-> op 1 select protocol (${ext_ip}:${ext_port}, mode=${conn.transport_mode})')

			sel := json_select_protocol(ext_ip, ext_port, conn.transport_mode)
			ws.write_string(sel)!
		}
		4 {
			msg := json2.decode[SessionDescriptionMessage](raw)!
			conn.dave_version = msg.d.dave_protocol_version
			conn.transport_mode = if msg.d.mode != '' { msg.d.mode } else { conn.transport_mode }
			conn.secret_key = msg.d.secret_key.clone()
			conn.refresh_transport_cipher()
			conn.log_at(.info, '<- op 4 session description (dave_v=${conn.dave_version}, mode=${conn.transport_mode}, key_len=${conn.secret_key.len})')

			if conn.dave_version > 0 {
				conn.reset_mls(mut ws, conn.dave_version, cfg.initial_user_ids)!
			} else {
				conn.dave_ready = true
				conn.mark_ready()
				conn.emit(.ready, '')
			}
		}
		6 {
			conn.log_at(.dbg, '<- op 6 heartbeat ack')
		}
		8 {
			msg := json2.decode[HelloMessage](raw)!
			if msg.d.heartbeat_interval > 0 {
				conn.hb_interval = msg.d.heartbeat_interval
			}
			conn.log_at(.info, '<- op 8 hello (hb=${conn.hb_interval}ms) -> op 0 identify')

			ident := json_identify(cfg.guild_id, cfg.user_id, cfg.session_id, cfg.token, 1)
			ws.write_string(ident)!

			spawn fn [mut ws, mut conn] () {
				for {
					time.sleep(conn.hb_interval * time.millisecond)
					if conn.stopped || conn.ws_closed {
						break
					}
					hb := json_heartbeat(time.now().unix_milli(), conn.last_seq)
					ws.write_string(hb) or {
						conn.ws_closed = true
						conn.log_at(.warn, 'heartbeat write failed: ${err}')
						break
					}
				}
			}()
		}
		11 {
			msg := json2.decode[ClientsConnectMessage](raw) or { return }
			for uid in msg.d.user_ids {
				if uid != '' {
					conn.session.add_recognized_user(uid)
				}
			}
			conn.log_at(.dbg, '<- op 11 clients connect (${msg.d.user_ids.len} users)')
		}
		13 {
			msg := json2.decode[ClientDisconnectMessage](raw) or { return }
			if msg.d.user_id != '' {
				conn.session.remove_recognized_user(msg.d.user_id)
				conn.log_at(.dbg, '<- op 13 client disconnect (${msg.d.user_id})')
			}
		}
		21 {
			msg := json2.decode[PrepareTransitionMessage](raw) or { return }
			conn.log_at(.info, '<- op 21 prepare transition (id=${msg.d.transition_id}, v=${msg.d.protocol_version})')
			if msg.d.protocol_version == 0 {
				conn.dave_version = 0
			}
			conn.send_ack(mut ws, msg.d.transition_id)
		}
		22 {
			conn.log_at(.info, '<- op 22 execute transition')
			conn.activate_dave_epoch(mut ws, 'op 22 execute', 0)
		}
		24 {
			msg := json2.decode[PrepareEpochMessage](raw) or { return }
			version := if msg.d.protocol_version > 0 {
				msg.d.protocol_version
			} else if conn.dave_version > 0 {
				conn.dave_version
			} else {
				u16(1)
			}
			conn.dave_version = version
			conn.log_at(.info, '<- op 24 prepare epoch (epoch=${msg.d.epoch}, v=${version})')
			conn.reset_mls(mut ws, version, cfg.initial_user_ids)!
		}
		else {
			conn.log_at(.dbg, '<- unhandled text op=${env.op}')
		}
	}
}
