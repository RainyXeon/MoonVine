module voice

import strings

pub struct VoiceConfig {
pub mut:
	guild_id         string
	channel_id       string
	user_id          string
	session_id       string
	token            string
	endpoint         string
	initial_user_ids []string
}

pub fn (cfg VoiceConfig) ready() bool {
	return cfg.channel_id != '' && cfg.session_id != '' && cfg.token != '' && cfg.endpoint != ''
}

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
