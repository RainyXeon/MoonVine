module voice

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
