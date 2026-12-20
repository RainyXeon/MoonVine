module voice

import net.websocket

// reset_mls reinitializes the DAVE MLS session with recognized users and sends a new op 26 key package.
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

// recover_invalid_group sends op 31 for transition_id and resets the local MLS session.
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

// activate_dave_epoch installs the current MLS key ratchet on the encryptor, marks the connection ready, and emits ready.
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
