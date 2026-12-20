module voice

import strings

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
