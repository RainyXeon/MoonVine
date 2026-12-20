module core

import net.websocket
import time
import x.json2

// connect opens a WebSocket connection to gateway_url and attaches message, close, and error callbacks.
pub fn (mut listener GatewayClientListener) connect(gateway_url string) !&websocket.Client {
	if listener.gateway.client.token.len == 0 {
		return error('BOT_TOKEN_NOT_FOUND')
	}
	listener.start_workers(default_gateway_workers)
	url := gateway_url.trim_right('/')
	listener.emit_debug('Connecting to Gateway: ${url}/?v=10&encoding=json')
	if listener.gateway.get_state() == .reconnecting {
		listener.emit_reconnect(listener.gateway.session_id != '')
	}
	mut ws := websocket.new_client('${url}/?v=10&encoding=json', websocket.ClientOpt{
		read_timeout: time.infinite
	})!
	ws.logger.set_level(.disabled)
	ws.on_message_ref(gateway_listener_on_message, voidptr(listener))
	ws.on_close_ref(gateway_listener_on_close, voidptr(listener))
	ws.on_error_ref(fn (mut ws websocket.Client, err string, ref voidptr) ! {
		mut listener := unsafe { &GatewayClientListener(ref) }
		listener.emit_debug('!! WebSocket error: ${err}')
		listener.emit_error(GatewayError{
			message: err
		})
	}, voidptr(listener))
	ws.connect()!
	listener.gateway.set_state(.awaiting_hello)
	listener.emit_debug('WebSocket connected; awaiting OP 10 HELLO')
	return ws
}

// listen blocks while reading frames from the gateway WebSocket until closed or errored.
pub fn (mut listener GatewayClientListener) listen(mut ws websocket.Client) ! {
	listener.emit_debug('Listening for Gateway events')
	ws.listen()!
}

// heartbeat checks whether a heartbeat is due and transmits it over ws.
pub fn (mut listener GatewayClientListener) heartbeat(mut ws websocket.Client, now_ms i64) ! {
	seq := listener.gateway.get_sequence()
	sent := listener.gateway.heartbeat_tracker.heartbeat(mut listener.gateway, mut ws, seq,
		now_ms) or {
		listener.emit_debug('!! Heartbeat failed: ${err}')
		return err
	}
	if sent {
		listener.emit_debug('-> Sending OP 1 Heartbeat (seq: ${seq})')
	}
}

// set_presence sends an OP 3 presence update over the active gateway WebSocket.
pub fn (mut listener GatewayClientListener) set_presence(presence PresenceUpdateParams) ! {
	if listener.gateway.get_state() != .ready {
		return error('GATEWAY_NOT_READY')
	}
	if isnil(listener.gateway.client.ws) || listener.gateway.client.ws.get_state() != .open {
		return error('GATEWAY_WEBSOCKET_NOT_CONNECTED')
	}
	listener.emit_debug('-> Sending OP 3 Presence Update (status: ${presence.status.str()}, activities: ${presence.activities.len}, afk: ${presence.afk})')
	listener.gateway.write_ws(mut listener.gateway.client.ws, gateway_presence_payload(presence))!
	listener.gateway.last_presence = presence
}

// set_presence updates the bot's gateway presence on the active client connection.
pub fn (mut this Client) set_presence(presence PresenceUpdateParams) ! {
	if isnil(this.gateway) {
		return error('GATEWAY_NOT_CONNECTED')
	}
	this.gateway.listener.set_presence(presence)!
}

fn (mut listener GatewayClientListener) emit_error(err GatewayError) {
	if err.code == 1000 && listener.last_error != none {
		return
	}
	listener.last_error = err
	listener.dispatch_event(listener.events.on_error, err)
}

fn (mut listener GatewayClientListener) emit_debug(msg string) {
	formatted := if msg.starts_with('[Gateway]: ') { msg } else { '[Gateway]: ${msg}' }
	if listener.events.on_debug.len > 0 {
		listener.dispatch_event(listener.events.on_debug, GatewayDebugEvent{
			message: formatted
		})
		return
	}
	if !isnil(listener.gateway) && !isnil(listener.gateway.client) {
		listener.gateway.client.emit_debug(formatted)
	}
}

fn (mut listener GatewayClientListener) emit_disconnect(code int, reason string, resumable bool) {
	listener.dispatch_event(listener.events.on_disconnect, GatewayDisconnectEvent{
		code:      code
		reason:    reason
		resumable: resumable
	})
}

fn (mut listener GatewayClientListener) emit_reconnect(resuming bool) {
	listener.dispatch_event(listener.events.on_reconnect, GatewayReconnectEvent{
		attempt:    listener.gateway.reconnect_attempt
		resuming:   resuming
		session_id: listener.gateway.session_id
	})
}

fn gateway_listener_on_message(mut ws websocket.Client, msg &websocket.Message, ref voidptr) ! {
	mut listener := unsafe { &GatewayClientListener(ref) }
	if msg.opcode != .text_frame {
		return
	}
	raw := msg.payload.bytestr()
	payload := json2.decode[GatewayPayload](raw) or {
		msg_err := 'Invalid Gateway payload: ${err}'
		listener.emit_debug('<- Failed to decode Gateway payload (${raw.len} bytes): ${err}')
		listener.emit_error(GatewayError{
			message: msg_err
		})
		return error(msg_err)
	}
	if sequence := payload.s {
		listener.gateway.set_sequence(sequence)
	}
	match payload.op {
		10 { listener.handle_op_hello(mut ws, raw)! }
		1 { listener.handle_op_heartbeat_request(mut ws)! }
		11 { listener.handle_op_heartbeat_ack() }
		3 { listener.handle_op_presence_update(payload)! }
		7 { listener.handle_op_reconnect()! }
		9 { listener.handle_op_invalid_session(payload)! }
		0 { listener.handle_op_dispatch(payload, raw.len)! }
		else { listener.emit_debug('<- Received unhandled Gateway opcode (OP ${payload.op})') }
	}
}

fn (mut listener GatewayClientListener) handle_op_hello(mut ws websocket.Client, raw string) ! {
	interval := gateway_heartbeat_interval(raw) or {
		listener.emit_debug('<- Invalid OP 10 HELLO payload: ${err}')
		listener.emit_error(GatewayError{
			message: err.msg()
		})
		return err
	}
	listener.gateway.set_heartbeat_interval(interval)
	listener.gateway.heartbeat_tracker.start(interval)!
	is_resuming := listener.gateway.session_id != ''
	listener.gateway.set_state(if is_resuming { .resuming } else { .identifying })
	listener.emit_debug('<- Received OP 10 HELLO (heartbeat_interval: ${interval}ms)')
	seq := listener.gateway.get_sequence()
	send_desc := if is_resuming {
		'OP 6 RESUME (session_id: ${listener.gateway.session_id}, seq: ${seq})'
	} else {
		'OP 2 IDENTIFY (intents: ${listener.gateway.intents})'
	}
	listener.emit_debug('-> Sending ${send_desc}')
	identify_or_resume := if is_resuming {
		gateway_resume_payload(listener.gateway.client.token, listener.gateway.session_id, seq)
	} else {
		gateway_identify_payload(listener.gateway.client.token, listener.gateway.intents,
			listener.gateway.identify_properties)
	}
	listener.gateway.write_ws(mut ws, identify_or_resume)!
}

fn (mut listener GatewayClientListener) handle_op_heartbeat_request(mut ws websocket.Client) ! {
	listener.emit_debug('<- Received server-requested heartbeat (OP 1)')
	if listener.gateway.heartbeat_tracker.is_awaiting_ack() {
		listener.gateway.set_state(.reconnecting)
		listener.emit_error(GatewayError{
			message: 'Gateway missed a heartbeat ACK'
		})
		return error('Gateway missed a heartbeat ACK')
	}
	seq := listener.gateway.get_sequence()
	listener.emit_debug('-> Sending OP 1 Heartbeat (seq: ${seq})')
	listener.gateway.write_ws(mut ws, gateway_heartbeat_payload(seq))!
	listener.gateway.heartbeat_tracker.mark_sent(time.now().unix_milli())
}

fn (mut listener GatewayClientListener) handle_op_heartbeat_ack() {
	listener.gateway.heartbeat_tracker.acknowledge(time.now().unix_milli())
	latency := listener.gateway.ping()
	listener.emit_debug('<- Received Heartbeat ACK (OP 11) — latency: ${latency}ms')
	listener.dispatch_event(listener.events.on_heartbeat_ack, latency)
}

fn (mut listener GatewayClientListener) handle_op_presence_update(payload GatewayPayload) ! {
	presence := json2.decode[PresenceUpdateParams](payload.d.json_str()) or {
		msg_err := 'Invalid Gateway presence update: ${err}'
		listener.emit_debug('<- Failed to decode OP 3 Presence Update: ${err}')
		listener.emit_error(GatewayError{
			message: msg_err
		})
		return error(msg_err)
	}
	listener.gateway.last_presence = presence
	listener.emit_debug('<- Received OP 3 Presence updated (status: ${presence.status.str()}, activities: ${presence.activities.len})')
}

fn (mut listener GatewayClientListener) handle_op_reconnect() ! {
	listener.gateway.set_state(.reconnecting)
	listener.emit_debug('<- Received OP 7 Reconnect from Discord')
	listener.emit_reconnect(listener.gateway.session_id != '')
	listener.emit_error(GatewayError{
		message: 'Gateway requested reconnect'
	})
	return error('Gateway requested reconnect')
}

fn (mut listener GatewayClientListener) handle_op_invalid_session(payload GatewayPayload) ! {
	listener.gateway.set_state(.reconnecting)
	resumable := payload.d.bool()
	if !resumable {
		listener.gateway.session_id = ''
	}
	listener.emit_debug('<- Received OP 9 Invalid Session (resumable: ${resumable})')
	listener.emit_reconnect(resumable)
	msg_err := if resumable {
		'Gateway invalidated session; reconnect may resume'
	} else {
		'Gateway invalidated session; identify required'
	}
	listener.emit_error(GatewayError{
		message: msg_err
	})
	return error(msg_err)
}

fn (mut listener GatewayClientListener) handle_op_dispatch(payload GatewayPayload, raw_len int) ! {
	dispatch := GatewayDispatch{
		op:       payload.op
		event:    payload.t or { '' }
		sequence: payload.s
		data:     payload.d
	}
	seq_label := if seq := payload.s { '${seq}' } else { 'none' }
	listener.emit_debug('<- Received OP 0 DISPATCH (${dispatch.event}, seq: ${seq_label}, ${raw_len} bytes)')
	listener.emit_dispatch(dispatch) or {
		listener.emit_debug('!! Failed to handle DISPATCH (${dispatch.event}): ${err}')
		listener.emit_error(GatewayError{
			message: err.msg()
		})
		return err
	}
}

fn gateway_listener_on_close(mut ws websocket.Client, code int, reason string, ref voidptr) ! {
	mut listener := unsafe { &GatewayClientListener(ref) }
	_ = ws.get_state()
	// Ignore follow-up 1000 client close frame if a real close/error was already processed
	if code == 1000 && listener.last_error != none {
		return
	}
	fatal := code in [4004, 4010, 4011, 4012, 4013, 4014]
	resumable := !fatal && code !in [4007, 4009]
	listener.gateway.set_state(if fatal { .closed } else { .reconnecting })
	if !resumable {
		listener.gateway.session_id = ''
	}
	clean_reason := if reason != '' { reason } else { 'Connection closed' }
	listener.emit_debug('WebSocket closed (${code}): ${clean_reason} (resumable: ${resumable})')
	listener.emit_disconnect(code, clean_reason, resumable)
	listener.emit_error(GatewayError{
		code:    code
		message: clean_reason
		fatal:   fatal
	})
}
