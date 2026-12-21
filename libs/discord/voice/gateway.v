module voice

import json2
import net
import net.websocket
import time

// send_binary_op sends a binary voice gateway frame prefixed with the given opcode byte.
pub fn (mut conn VoiceConnection) send_binary_op(mut ws websocket.Client, op u8, payload []u8) ! {
	mut frame := []u8{cap: 1 + payload.len}
	frame << op
	frame << payload
	conn.log_at(.dbg, '-> binary op=${op} len=${frame.len}')
	ws.write(frame, .binary_frame)!
}

// send_ack sends an op 23 transition acknowledgment for transition_id.
pub fn (mut conn VoiceConnection) send_ack(mut ws websocket.Client, transition_id u16) {
	payload := json_transition_ack(transition_id)
	conn.log_at(.dbg, '-> op 23 ack transition=${transition_id}')
	ws.write_string(payload) or {
		conn.log_at(.err, 'op 23 ack write failed (transition=${transition_id}): ${err}')
	}
}

// set_speaking sends an op 5 speaking state update if the voice WebSocket is still open.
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

// handle_binary processes incoming binary DAVE/MLS frames from the voice gateway.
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
			conn.handle_binary_transition(mut ws, body, initial_users, 'commit', 'op 29 commit', true)
		}
		30 {
			conn.handle_binary_transition(mut ws, body, initial_users, 'welcome', 'op 30 welcome', false)
		}
		else {
			conn.log_at(.dbg, '<- unhandled binary op=${op} (${body.len} bytes)')
		}
	}
}

fn (mut conn VoiceConnection) handle_binary_transition(mut ws websocket.Client, body []u8, initial_users []string, kind string, source string, is_commit bool) {
	if body.len < 2 {
		return
	}
	transition_id := (u16(body[0]) << 8) | u16(body[1])
	conn.log_at(.info, '<- ${source} (transition=${transition_id})')
	data := body[2..]
	if is_commit {
		conn.session.process_commit(data) or {
			conn.recover_invalid_group(mut ws, transition_id, initial_users, '${kind}: ${err}')
			return
		}
	} else {
		conn.session.process_welcome(data) or {
			conn.recover_invalid_group(mut ws, transition_id, initial_users, '${kind}: ${err}')
			return
		}
	}
	conn.send_ack(mut ws, transition_id)
	conn.activate_dave_epoch(mut ws, source, transition_id)
}

// handle_text decodes and dispatches incoming JSON text frames from the voice gateway.
pub fn (mut conn VoiceConnection) handle_text(mut ws websocket.Client, raw string, cfg VoiceConfig) ! {
	conn.log_at(.dbg, '<- text ${raw}')
	env := json2.decode[Envelope](raw) or {
		conn.log_at(.warn, 'non-JSON frame: ${raw}')
		return
	}

	match env.op {
		2 { conn.handle_ready(mut ws, raw)! }
		4 { conn.handle_session_description(mut ws, raw, cfg)! }
		6 { conn.log_at(.dbg, '<- op 6 heartbeat ack') }
		8 { conn.handle_hello(mut ws, raw, cfg)! }
		11 { conn.handle_clients_connect(raw) }
		13 { conn.handle_client_disconnect(raw) }
		21 { conn.handle_prepare_transition(mut ws, raw) }
		22 { conn.handle_execute_transition(mut ws) }
		24 { conn.handle_prepare_epoch(mut ws, raw, cfg)! }
		else { conn.log_at(.dbg, '<- unhandled text op=${env.op}') }
	}
}

fn (mut conn VoiceConnection) handle_ready(mut ws websocket.Client, raw string) ! {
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

fn (mut conn VoiceConnection) handle_session_description(mut ws websocket.Client, raw string, cfg VoiceConfig) ! {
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

fn (mut conn VoiceConnection) handle_hello(mut ws websocket.Client, raw string, cfg VoiceConfig) ! {
	msg := json2.decode[HelloMessage](raw)!
	if msg.d.heartbeat_interval > 0 {
		conn.hb_interval = msg.d.heartbeat_interval
	}
	conn.log_at(.info, '<- op 8 hello (hb=${conn.hb_interval}ms) -> op 0 identify')

	ident := json_identify(cfg.guild_id, cfg.user_id, cfg.session_id, cfg.token, 1)
	ws.write_string(ident)!

	conn.start_heartbeat(mut ws)
}

fn (mut conn VoiceConnection) start_heartbeat(mut ws websocket.Client) {
	spawn fn [mut ws, mut conn] () {
		for {
			time.sleep(conn.hb_interval * time.millisecond)
			if conn.stopped || conn.ws_closed {
				break
			}
			hb := json_heartbeat(time.now().unix_milli(), conn.last_seq)
			ws.write_string(hb) or {
				conn.ws_closed = true
				conn.handle_unexpected_close('heartbeat write failed: ${err}')
				break
			}
		}
	}()
}

fn (mut conn VoiceConnection) handle_clients_connect(raw string) {
	msg := json2.decode[ClientsConnectMessage](raw) or { return }
	for uid in msg.d.user_ids {
		if uid != '' {
			conn.session.add_recognized_user(uid)
		}
	}
	conn.log_at(.dbg, '<- op 11 clients connect (${msg.d.user_ids.len} users)')
}

fn (mut conn VoiceConnection) handle_client_disconnect(raw string) {
	msg := json2.decode[ClientDisconnectMessage](raw) or { return }
	if msg.d.user_id != '' {
		conn.session.remove_recognized_user(msg.d.user_id)
		conn.log_at(.dbg, '<- op 13 client disconnect (${msg.d.user_id})')
	}
}

fn (mut conn VoiceConnection) handle_prepare_transition(mut ws websocket.Client, raw string) {
	msg := json2.decode[PrepareTransitionMessage](raw) or { return }
	conn.log_at(.info, '<- op 21 prepare transition (id=${msg.d.transition_id}, v=${msg.d.protocol_version})')
	if msg.d.protocol_version == 0 {
		conn.dave_version = 0
	}
	conn.send_ack(mut ws, msg.d.transition_id)
}

fn (mut conn VoiceConnection) handle_execute_transition(mut ws websocket.Client) {
	conn.log_at(.info, '<- op 22 execute transition')
	conn.activate_dave_epoch(mut ws, 'op 22 execute', 0)
}

fn (mut conn VoiceConnection) handle_prepare_epoch(mut ws websocket.Client, raw string, cfg VoiceConfig) ! {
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
