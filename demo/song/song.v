module main

import crypto.aes
import json2
import discord.dave
import discord
import ffmpeg.libavcodec
import ffmpeg.libavformat
import ffmpeg.libavutil
import ffmpeg.libswresample
import net
import net.websocket
import os
import strings
import sync
import time
import x.crypto.chacha20
import x.crypto.chacha20poly1305

struct StreamControl {
mut:
	mtx     sync.Mutex
	stopped bool
}

fn (mut ctrl StreamControl) is_stopped() bool {
	ctrl.mtx.@lock()
	v := ctrl.stopped
	ctrl.mtx.unlock()
	return v
}

fn (mut ctrl StreamControl) stop() {
	ctrl.mtx.@lock()
	ctrl.stopped = true
	ctrl.mtx.unlock()
}

// ---------------------------------------------------------------------------
// Inbound Voice Gateway Payloads (v8)
// ---------------------------------------------------------------------------

struct Envelope {
	op int
}

struct HelloData {
	heartbeat_interval int
}

struct HelloMessage {
	op int
	d  HelloData
}

struct ReadyData {
	ssrc  u32
	ip    string
	port  u16
	modes []string
}

struct ReadyMessage {
	op int
	d  ReadyData
}

struct SessionDescriptionData {
	mode                  string
	secret_key            []u8
	dave_protocol_version u16
}

struct SessionDescriptionMessage {
	op int
	d  SessionDescriptionData
}

struct ClientsConnectData {
	user_ids []string
}

struct ClientsConnectMessage {
	op int
	d  ClientsConnectData
}

struct ClientDisconnectData {
	user_id string
}

struct ClientDisconnectMessage {
	op int
	d  ClientDisconnectData
}

struct PrepareTransitionData {
	transition_id    u16
	protocol_version u16
}

struct PrepareTransitionMessage {
	op int
	d  PrepareTransitionData
}

struct PrepareEpochData {
	epoch            int
	protocol_version u16
}

struct PrepareEpochMessage {
	op int
	d  PrepareEpochData
}

// ---------------------------------------------------------------------------
// Logging Helpers
// ---------------------------------------------------------------------------

enum LogLevel {
	dbg
	info
	warn
	err
}

fn debug_enabled() bool {
	v := os.getenv('VOICE_DEBUG').to_lower()
	return v == '1' || v == 'true' || v == 'yes'
}

fn stub_stream_enabled() bool {
	v := os.getenv('VOICE_STUB_STREAM').to_lower()
	return v == '1' || v == 'true' || v == 'yes'
}

fn bot_log(level LogLevel, msg string) {
	ts := time.now().format_ss_milli()
	tag := match level {
		.dbg { 'DBG' }
		.info { 'INF' }
		.warn { 'WRN' }
		.err { 'ERR' }
	}
	line := '${ts} [${tag}] [bot] ${msg}'
	if level == .err || level == .warn {
		eprintln(line)
	} else {
		println(line)
	}
}

fn (conn &VoiceConnection) log_at(level LogLevel, msg string) {
	if level == .dbg && !conn.debug {
		return
	}
	elapsed := time.now().unix_milli() - conn.started_at
	tag := match level {
		.dbg { 'DBG' }
		.info { 'INF' }
		.warn { 'WRN' }
		.err { 'ERR' }
	}
	line := '${time.now().format_ss_milli()} [${tag}] [voice g=${conn.guild_id} c=${conn.channel_id} +${elapsed}ms] ${msg}'
	if level == .err || level == .warn {
		eprintln(line)
	} else {
		println(line)
	}
}

// ---------------------------------------------------------------------------
// Stream Queue & FFmpeg HTTP Producer
// ---------------------------------------------------------------------------

enum FrameEvent {
	frame
	underrun
	eof
}

struct QueuedFrame {
	event FrameEvent
	data  []u8
}

fn push_encoded_packets(mut enc libavcodec.CodecContext, mut out_pkt libavcodec.Packet, tx chan QueuedFrame, mut ctrl StreamControl) ! {
	for {
		if ctrl.is_stopped() {
			return
		}
		if !enc.receive_packet(mut out_pkt)! {
			break
		}
		raw := out_pkt.bytes()
		if raw.len > 0 {
			tx <- QueuedFrame{
				event: .frame
				data:  raw.clone()
			}
		}
	}
}

fn stream_http_to_opus(url string, tx chan QueuedFrame, mut ctrl StreamControl, log_fn fn (LogLevel, string)) {
	defer {
		log_fn(.info, 'producer exiting; sending EOF')
		tx <- QueuedFrame{ event: .eof }
	}

	log_fn(.info, 'producer start url="${url}" stub=${stub_stream_enabled()}')
	if stub_stream_enabled() {
		for i in 0 .. 5 {
			if ctrl.is_stopped() {
				return
			}
			log_fn(.info, 'producer stub tick ${i}')
			time.sleep(20 * time.millisecond)
		}
		return
	}

	log_fn(.dbg, 'producer step 1: open_input')
	mut fmt := libavformat.open_input(url) or {
		log_fn(.err, 'ffmpeg open_input failed for "${url}": ${err}')
		return
	}
	defer { fmt.close() }

	log_fn(.dbg, 'producer step 2: find_best_audio_stream')
	stream_info := fmt.find_best_audio_stream() or {
		log_fn(.err, 'no audio stream found in "${url}": ${err}')
		return
	}
	par := fmt.stream_codecpar(stream_info.stream_index) or {
		log_fn(.err, 'missing codecpar for stream ${stream_info.stream_index}')
		return
	}
	decoder := libavcodec.find_decoder(stream_info.codec_id) or {
		log_fn(.err, 'decoder not found for ${libavcodec.codec_id_name(stream_info.codec_id)}')
		return
	}
	mut dec := libavcodec.new_codec_context(decoder) or {
		log_fn(.err, 'new_codec_context failed: ${err}')
		return
	}
	defer { dec.free() }
	dec.apply_parameters(par) or {
		log_fn(.err, 'apply_parameters failed: ${err}')
		return
	}
	dec.open(decoder) or {
		log_fn(.err, 'decoder open failed: ${err}')
		return
	}

	log_fn(.dbg, 'producer step 3: inspect decoder context')
	if dec.ptr == unsafe { nil } {
		log_fn(.err, 'decoder ptr is nil after open')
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
		log_fn(.err, 'invalid decoder sample_fmt for "${url}": fmt=${int(src_fmt)}')
		return
	}

	log_fn(.info, 'resampler input: ch=${src_ch} fmt=${int(src_fmt)} rate=${src_rate} -> stereo s16 48000')
	mut swr := libswresample.new_resampler(2, .s16, 48000, src_ch, src_fmt, src_rate) or {
		log_fn(.err, 'new_resampler failed: ${err}')
		return
	}
	defer { swr.free() }

	mut enc := libavcodec.new_opus_encoder(64000) or {
		log_fn(.err, 'new_opus_encoder failed: ${err}')
		return
	}
	defer { enc.free() }

	mut fifo := libavutil.new_audio_fifo(.s16, 2, 8192) or {
		log_fn(.err, 'new_audio_fifo failed: ${err}')
		return
	}
	defer { fifo.free() }

	mut in_pkt := libavcodec.new_packet() or { return }
	defer { in_pkt.free() }
	mut out_pkt := libavcodec.new_packet() or { return }
	defer { out_pkt.free() }
	mut dec_frame := libavutil.new_frame() or { return }
	defer { dec_frame.free() }

	mut next_pts := i64(0)
	mut iter := 0

	log_fn(.dbg, 'producer step 4: entering packet loop')
	for {
		if ctrl.is_stopped() {
			log_fn(.info, 'producer stopped flag observed at iter=${iter}')
			break
		}
		if iter == 0 {
			log_fn(.dbg, 'producer calling read_packet #0')
		}
		more := fmt.read_packet(mut in_pkt) or {
			log_fn(.warn, 'read_packet error on stream: ${err}')
			break
		}
		if iter == 0 {
			log_fn(.dbg, 'producer read_packet #0 -> more=${more}')
		}
		if !more {
			break
		}
		if in_pkt.stream_index() != stream_info.stream_index {
			iter++
			continue
		}

		dec.send_packet(&in_pkt) or {
			iter++
			continue
		}
		for {
			got_frame := dec.receive_frame(mut dec_frame) or {
				log_fn(.warn, 'receive_frame error: ${err}')
				break
			}
			if !got_frame {
				break
			}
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

			for fifo.size() >= 960 {
				if ctrl.is_stopped() {
					break
				}
				mut opus_in := libavutil.new_audio_frame(960, 48000, .s16, 2) or { break }
				opus_in.make_writable() or {
					opus_in.free()
					break
				}
				out_planes := [opus_in.data(0)]
				fifo.read(&voidptr(out_planes.data), 960) or {
					opus_in.free()
					break
				}
				opus_in.set_pts(next_pts)
				next_pts += 960
				enc.send_frame(&opus_in) or {
					opus_in.free()
					break
				}
				opus_in.free()

				push_encoded_packets(mut enc, mut out_pkt, tx, mut ctrl) or { break }
			}
		}
		iter++
	}

	enc.send_frame(&libavutil.Frame{}) or {}
	push_encoded_packets(mut enc, mut out_pkt, tx, mut ctrl) or {}
}

// ---------------------------------------------------------------------------
// Raw JSON Builders (no json2.encode on outbound WS text frames)
// ---------------------------------------------------------------------------

fn escape_json(s string) string {
	mut out := strings.new_builder(s.len + 8)
	for ch in s {
		match ch {
			`"` { out.write_string('\\"') }
			`\\` { out.write_string('\\\\') }
			`\n` { out.write_string('\\n') }
			`\r` { out.write_string('\\r') }
			`\t` { out.write_string('\\t') }
			else { out.write_u8(ch) }
		}
	}
	return out.str()
}

fn json_identify(server_id string, user_id string, session_id string, token string, max_dave_version int) string {
	return '{"op":0,"d":{"server_id":"${escape_json(server_id)}","user_id":"${escape_json(user_id)}","session_id":"${escape_json(session_id)}","token":"${escape_json(token)}","max_dave_protocol_version":${max_dave_version}}}'
}

fn json_select_protocol(address string, port u16, mode string) string {
	return '{"op":1,"d":{"protocol":"udp","data":{"address":"${escape_json(address)}","port":${port},"mode":"${escape_json(mode)}"}}}'
}

fn json_heartbeat(t i64, seq_ack int) string {
	return '{"op":3,"d":{"t":${t},"seq_ack":${seq_ack}}}'
}

fn json_speaking(speaking int, delay int, ssrc u32) string {
	return '{"op":5,"d":{"speaking":${speaking},"delay":${delay},"ssrc":${ssrc}}}'
}

fn json_transition_ack(transition_id u16) string {
	return '{"op":23,"d":{"transition_id":${transition_id}}}'
}

// ---------------------------------------------------------------------------
// Connection State
// ---------------------------------------------------------------------------

struct VoiceConfig {
mut:
	guild_id         string
	channel_id       string
	user_id          string
	session_id       string
	token            string
	endpoint         string
	initial_user_ids []string
}

fn (cfg VoiceConfig) ready() bool {
	return cfg.channel_id != '' && cfg.session_id != '' && cfg.token != '' && cfg.endpoint != ''
}

pub struct VoiceConnection {
pub mut:
	guild_id       string
	channel_id     string
	user_id        string
	ssrc           u32
	transport_mode string
	secret_key     []u8
	dave_version   u16
	dave_ready     bool
	connected      bool
mut:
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
	challenge_timeout_ms i64 = 5000
	pending_url          string
	rtp_seq              u16
	rtp_timestamp        u32
	nonce_counter        u32
	debug                bool
}

// ---------------------------------------------------------------------------
// DAVE & Transport Helpers
// ---------------------------------------------------------------------------

fn build_ws_url(endpoint string) string {
	mut clean := endpoint.replace(':443', '').replace(':80', '')
	sep := if clean.contains('?') { '&' } else { '?' }
	return 'wss://${clean}${sep}v=8'
}

fn pick_mode(modes []string) string {
	for preferred in ['aead_xchacha20_poly1305_rtpsize', 'aead_aes256_gcm_rtpsize'] {
		if preferred in modes {
			return preferred
		}
	}
	return if modes.len > 0 { modes[0] } else { 'aead_xchacha20_poly1305_rtpsize' }
}

fn build_rtp_header(seq u16, ts u32, ssrc u32) []u8 {
	mut h := []u8{len: 12}
	h[0] = 0x80
	h[1] = 0x78
	h[2] = u8(seq >> 8)
	h[3] = u8(seq & 0xff)
	h[4] = u8(ts >> 24)
	h[5] = u8((ts >> 16) & 0xff)
	h[6] = u8((ts >> 8) & 0xff)
	h[7] = u8(ts & 0xff)
	h[8] = u8(ssrc >> 24)
	h[9] = u8((ssrc >> 16) & 0xff)
	h[10] = u8((ssrc >> 8) & 0xff)
	h[11] = u8(ssrc & 0xff)
	return h
}

fn discover_udp_endpoint(mut udp net.UdpConn, ssrc u32) !(string, u16) {
	mut req := []u8{len: 74, init: 0}
	req[1] = 0x01
	req[3] = 0x46
	req[4] = u8(ssrc >> 24)
	req[5] = u8(ssrc >> 16)
	req[6] = u8(ssrc >> 8)
	req[7] = u8(ssrc)

	udp.write(req)!

	mut resp := []u8{len: 74}
	n, _ := udp.read(mut resp)!
	if n < 74 {
		return error('short UDP discovery reply (${n} bytes)')
	}

	mut end := 8
	for end < 72 && resp[end] != 0 {
		end++
	}
	ip := resp[8..end].bytestr()
	port := (u16(resp[72]) << 8) | u16(resp[73])
	return ip, port
}

fn (mut conn VoiceConnection) send_binary_op(mut ws websocket.Client, op u8, payload []u8) ! {
	mut frame := []u8{cap: 1 + payload.len}
	frame << op
	frame << payload
	conn.log_at(.dbg, '-> binary op=${op} len=${frame.len}')
	ws.write(frame, .binary_frame)!
}

fn (mut conn VoiceConnection) refresh_transport_cipher() {
	conn.gcm = none
	if conn.transport_mode == 'aead_aes256_gcm_rtpsize' && conn.secret_key.len == 32 {
		gcm := aes.new_aes_gcm(conn.secret_key) or {
			conn.log_at(.err, 'failed to initialize AES-GCM cipher: ${err}')
			return
		}
		conn.gcm = gcm
	}
}

fn (mut conn VoiceConnection) send_ack(mut ws websocket.Client, transition_id u16) {
	payload := json_transition_ack(transition_id)
	conn.log_at(.dbg, '-> op 23 ack transition=${transition_id}')
	ws.write_string(payload) or {
		conn.log_at(.err, 'op 23 ack write failed (transition=${transition_id}): ${err}')
	}
}

fn (mut conn VoiceConnection) seal_transport_packet(rtp_header []u8, payload []u8) ![]u8 {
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

fn (mut conn VoiceConnection) send_opus_frame(opus_frame []u8) ! {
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

fn (mut conn VoiceConnection) set_speaking(mut ws websocket.Client, speaking int) {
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
	conn.stopped = true
	conn.connected = false
	conn.ws_closed = true
	if !isnil(conn.ws) {
		conn.ws.close(1000, 'closing connection') or {}
	}
	if !isnil(conn.udp) {
		conn.udp.close() or {}
	}
}

pub fn (mut conn VoiceConnection) play_url(url string) {
	conn.pending_url = url
	conn.stopped = false
	conn.paused = false
	if conn.dave_activated && conn.ws != unsafe { nil } && !conn.ws_closed {
		conn.stream_started = false
		conn.start_url_stream(mut conn.ws, url)
	}
}

fn (mut conn VoiceConnection) start_url_stream(mut ws websocket.Client, url string) {
	if url == '' || conn.stream_started {
		return
	}
	conn.stream_started = true
	conn.stopped = false
	conn.paused = false

	conn.set_speaking(mut ws, 1)

	mut tx := chan QueuedFrame{cap: 100}
	mut ctrl := &StreamControl{}
	log_cb := fn [mut conn] (level LogLevel, msg string) {
		conn.log_at(level, msg)
	}

	conn.log_at(.info, 'spawning producer and send_loop for url="${url}"')
	spawn stream_http_to_opus(url, tx, mut ctrl, log_cb)

	spawn fn [mut conn, mut ws, tx, mut ctrl] () {
		frame_ms := i64(20)
		mut origin_ms := time.now().unix_milli()
		mut sent_frames := i64(0)
		mut underrun_since_ms := i64(0)
		mut challenge_fired := false
		mut logged_underrun := false

		for {
			if conn.stopped || conn.ws_closed || isnil(conn.udp) {
				ctrl.stop()
				conn.log_at(.info, 'stream loop stopped (sent=${sent_frames})')
				break
			}

			if conn.paused {
				time.sleep(20 * time.millisecond)
				origin_ms = time.now().unix_milli() - (sent_frames * frame_ms)
				continue
			}

			now_ms := time.now().unix_milli()
			mut item := QueuedFrame{ event: .underrun }
			select {
				q := <-tx {
					item = q
				}
				else {
				}
			}

			match item.event {
				.eof {
					conn.log_at(.info, 'stream EOF (sent=${sent_frames})')
					break
				}
				.underrun {
					if underrun_since_ms == 0 {
						underrun_since_ms = now_ms
						if !logged_underrun {
							logged_underrun = true
							conn.log_at(.dbg, 'buffer underrun; starting challenge window')
						}
					} else if !challenge_fired && (now_ms - underrun_since_ms) >= conn.challenge_timeout_ms {
						challenge_fired = true
						conn.paused = true
						conn.log_at(.warn, 'stream stuck for ${conn.challenge_timeout_ms}ms; pausing')
					}
					time.sleep(5 * time.millisecond)
					continue
				}
				.frame {
					underrun_since_ms = 0
					logged_underrun = false
					challenge_fired = false
					conn.send_opus_frame(item.data) or {
						conn.log_at(.err, 'send_opus_frame failed: ${err}')
						ctrl.stop()
						break
					}
					sent_frames++
					if sent_frames == 1 || sent_frames % 250 == 0 {
						conn.log_at(.dbg, 'streamed ${sent_frames} Opus frames')
					}
				}
			}

			target_ms := origin_ms + (sent_frames * frame_ms)
			sleep_ms := target_ms - time.now().unix_milli()
			if sleep_ms > 0 {
				time.sleep(sleep_ms * time.millisecond)
			}
		}

		conn.set_speaking(mut ws, 0)
		conn.stream_started = false
	}()
}

fn (mut conn VoiceConnection) reset_mls(mut ws websocket.Client, version u16, initial_users []string) ! {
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

fn (mut conn VoiceConnection) recover_invalid_group(mut ws websocket.Client, transition_id u16, initial_users []string, reason string) {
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

fn (mut conn VoiceConnection) mark_ready() {
	conn.connected = true
	select {
		conn.ready_signal <- true {
		}
		else {
		}
	}
}

fn (mut conn VoiceConnection) activate_dave_epoch(mut ws websocket.Client, source string, transition_id u16) {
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
	if conn.pending_url != '' {
		conn.start_url_stream(mut ws, conn.pending_url)
	}
}

fn (mut conn VoiceConnection) handle_binary(mut ws websocket.Client, payload []u8, initial_users []string) ! {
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

fn (mut conn VoiceConnection) handle_text(mut ws websocket.Client, raw string, cfg VoiceConfig) ! {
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
				if conn.pending_url != '' {
					conn.start_url_stream(mut ws, conn.pending_url)
				}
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

fn connect_voice(cfg VoiceConfig, pending_url string) !&VoiceConnection {
	session := dave.new_session()!
	encryptor := dave.new_encryptor()
	ws_url := build_ws_url(cfg.endpoint)

	mut conn := &VoiceConnection{
		guild_id:     cfg.guild_id
		channel_id:   cfg.channel_id
		user_id:      cfg.user_id
		session:      session
		encryptor:    encryptor
		pending_url:  pending_url
		started_at:   time.now().unix_milli()
		ready_signal: chan bool{cap: 1}
		debug:        debug_enabled()
	}

	mut ws := websocket.new_client(ws_url)!
	conn.ws = ws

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

	conn.log_at(.info, 'connecting to ${ws_url}')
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
			return conn
		}
		reason := <-closed_signal {
			conn.close()
			return error('voice socket closed before ready: ${reason}')
		}
	}
	return error('unreachable')
}

// ---------------------------------------------------------------------------
// Bot Application
// ---------------------------------------------------------------------------

struct Bot {
mut:
	mtx           sync.Mutex
	user_id       string
	configs       map[string]VoiceConfig
	user_channels map[string]string
	pending_urls  map[string]string
	connections   map[string]&VoiceConnection
}

fn (b Bot) collect_unlocked(guild_id string, channel_id string) []string {
	mut users := []string{}
	prefix := '${guild_id}:'
	for key, ch in b.user_channels {
		if key.starts_with(prefix) && ch == channel_id {
			users << key.all_after(prefix)
		}
	}
	return users
}

fn (mut b Bot) maybe_connect(guild_id string) {
	b.mtx.@lock()
	mut cfg := b.configs[guild_id] or {
		b.mtx.unlock()
		return
	}
	if !cfg.ready() {
		b.mtx.unlock()
		return
	}
	if existing := b.connections[guild_id] {
		if existing.connected && existing.channel_id == cfg.channel_id {
			b.mtx.unlock()
			return
		}
	}

	url := b.pending_urls[guild_id] or { '' }
	cfg.initial_user_ids = b.collect_unlocked(guild_id, cfg.channel_id)
	mut pending := cfg
	pending.token = ''
	b.configs[guild_id] = pending
	b.mtx.unlock()

	spawn fn [mut b, cfg, url] () {
		conn := connect_voice(cfg, url) or {
			bot_log(.err, 'connect failed (guild=${cfg.guild_id}, channel=${cfg.channel_id}): ${err}')
			return
		}
		b.mtx.@lock()
		if old := b.connections[cfg.guild_id] {
			if old != conn {
				old.close()
			}
		}
		b.connections[cfg.guild_id] = conn
		ready := conn.dave_ready
		b.mtx.unlock()

		bot_log(.info, 'voice active (guild=${cfg.guild_id}, channel=${cfg.channel_id}, ssrc=${conn.ssrc}, dave_ready=${ready})')
	}()
}

fn main() {
	token := os.getenv('TEST_BOT_TOKEN')
	if token == '' {
		bot_log(.err, 'Set TEST_BOT_TOKEN first')
		exit(1)
	}

	mut app := &Bot{}
	mut client := discord.new_class_bot_client()
	client.intents(discord.GatewayIntent.default_with(.message_content))
	client.login(token)

	client.on_ready(fn [mut app] (ev discord.ReadyEvent) {
		app.mtx.@lock()
		app.user_id = ev.user.id
		app.mtx.unlock()
		bot_log(.info, 'logged in as ${ev.user.username} — use `d!join <channel_id>` or `d!play <channel_id> <url>`')
	})

	client.on_voice_state_update(fn [mut app] (ev discord.VoiceStateEvent) {
		guild_id := ev.guild_id or { '' }
		channel_id := ev.channel_id or { '' }
		key := '${guild_id}:${ev.user_id}'

		app.mtx.@lock()
		if channel_id == '' {
			app.user_channels.delete(key)
		} else {
			app.user_channels[key] = channel_id
		}

		is_self := ev.user_id == app.user_id
		mut old_conn := &VoiceConnection(unsafe { nil })
		if is_self {
			mut cfg := app.configs[guild_id]
			cfg.guild_id = guild_id
			cfg.channel_id = channel_id
			cfg.user_id = ev.user_id
			cfg.session_id = ev.session_id
			app.configs[guild_id] = cfg
			if channel_id == '' {
				if existing := app.connections[guild_id] {
					old_conn = existing
					app.connections.delete(guild_id)
				}
			}
		}
		app.mtx.unlock()

		if old_conn != unsafe { nil } {
			old_conn.close()
		}

		if is_self && channel_id != '' {
			app.maybe_connect(guild_id)
		}
	})

	client.on_voice_server_update(fn [mut app] (ev discord.VoiceServerEvent) {
		guild_id := ev.guild_id or { return }
		endpoint := ev.endpoint or { return }

		app.mtx.@lock()
		mut cfg := app.configs[guild_id]
		cfg.guild_id = guild_id
		cfg.token = ev.token
		cfg.endpoint = endpoint
		app.configs[guild_id] = cfg
		app.mtx.unlock()

		app.maybe_connect(guild_id)
	})

	client.on_message_create(fn [mut app, mut client] (msg discord.Message) {
		guild_id := msg.guild_id or { return }
		content := msg.content.trim_space()

		if content.starts_with('d!play') {
			rest := content.all_after('d!play').trim_space()
			parts := rest.split_nth(' ', 2)
			if parts.len < 2 || parts[0] == '' || parts[1] == '' {
				client.channels.send_message(msg.channel_id,
					content: 'Usage: `d!play <channel_id> <http_url>`'
				) or {}
				return
			}
			vc_id := parts[0].trim_space()
			url := parts[1].trim_space()

			app.mtx.@lock()
			app.pending_urls[guild_id] = url
			mut existing := app.connections[guild_id] or { unsafe { nil } }
			app.mtx.unlock()

			mut guild := client.guilds.fetch(guild_id) or {
				bot_log(.err, 'guild fetch failed (guild=${guild_id}): ${err}')
				return
			}
			guild.set_voice_state(
				channel_id: vc_id
				self_mute:  false
				self_deaf:  true
			) or {
				client.channels.send_message(msg.channel_id, content: 'Voice join failed: ${err}') or {}
				return
			}

			if existing != unsafe { nil } && existing.connected {
				existing.play_url(url)
			}
			client.channels.send_message(msg.channel_id,
				content: 'Streaming `${url}` in <#${vc_id}>.'
			) or {}
			return
		}

		if !content.starts_with('d!join') {
			return
		}

		user_vc := content.all_after('d!join').trim_space()
		if user_vc == '' {
			client.channels.send_message(msg.channel_id, content: 'Usage: `d!join <channel_id>`') or {}
			return
		}

		mut guild := client.guilds.fetch(guild_id) or {
			bot_log(.err, 'guild fetch failed (guild=${guild_id}): ${err}')
			return
		}

		guild.set_voice_state(
			channel_id: user_vc
			self_mute:  false
			self_deaf:  true
		) or {
			client.channels.send_message(msg.channel_id, content: 'Voice join failed: ${err}') or {}
			return
		}

		client.channels.send_message(msg.channel_id,
			content: 'Join <#${user_vc}>.'
		) or {}
	})

	client.connect() or {
		bot_log(.err, 'client stopped: ${err}')
		exit(1)
	}
}
