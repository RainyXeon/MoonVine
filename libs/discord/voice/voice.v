module voice

import crypto.aes
import libs.discord.dave
import net
import net.websocket
import time

// VoiceEventKind identifies lifecycle and playback events emitted by a VoiceConnection.
pub enum VoiceEventKind {
	ready
	disconnected
	stream_eof
	stream_error
}

// VoiceEvent describes a lifecycle or stream event emitted by a VoiceConnection.
pub struct VoiceEvent {
pub:
	kind       VoiceEventKind
	guild_id   string
	channel_id string
	ssrc       u32
	error      string
}

// VoiceEventHandler receives lifecycle and stream events from a VoiceConnection.
pub type VoiceEventHandler = fn (VoiceEvent)

// VoiceConnection manages a Discord voice gateway session, DAVE E2EE state, UDP transport, and audio streaming.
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

// new_voice_connection initializes DAVE state and a voice WebSocket client for cfg without connecting yet.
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

// connect opens the voice WebSocket, starts listening for gateway events, and blocks until ready or closed.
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

// mark_ready marks the connection as connected and unblocks any pending connect() call.
pub fn (mut conn VoiceConnection) mark_ready() {
	conn.connected = true
	select {
		conn.ready_signal <- true {
		}
		else {
		}
	}
}

// close stops any active media stream and closes the voice WebSocket and UDP socket.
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
