module core

import x.json2

// GatewayDispatch represents a decoded OP 0 DISPATCH envelope from the Discord Gateway.
pub struct GatewayDispatch {
pub:
	op       int
	event    string
	sequence ?int
pub mut:
	data     json2.Any
}

// decode unmarshals the dispatch event's JSON data payload into type T.
pub fn (dispatch GatewayDispatch) decode[T]() !T {
	return json2.decode[T](dispatch.data.json_str()) or {
		return error('Failed to decode ${dispatch.event} dispatch: ${err}')
	}
}

// GatewayHello represents the payload data of an OP 10 HELLO frame.
pub struct GatewayHello {
pub:
	heartbeat_interval int
}

// GatewayIdentify represents the payload data of an OP 2 IDENTIFY frame.
pub struct GatewayIdentify {
pub:
	token           string
	properties      GatewayIdentifyProperties @[json: 'properties']
	intents         u32
	compress        ?bool
	large_threshold ?int
}

// GatewayIdentifyProperties reports client OS, browser, and device metadata during IDENTIFY.
pub struct GatewayIdentifyProperties {
pub:
	os      string
	browser string
	device  string
}

// GatewayResume represents the payload data of an OP 6 RESUME frame.
pub struct GatewayResume {
pub:
	token      string
	session_id string
	seq        int
}

// GatewayPayload represents the raw top-level envelope for every Discord Gateway frame.
pub struct GatewayPayload {
pub:
	op int
	d  json2.Any
	s  ?int
	t  ?string
}

// GatewayInfo holds the Gateway WebSocket URL and recommended shard count from /gateway/bot.
pub struct GatewayInfo {
pub:
	url    string
	shards int
}

// GatewayError describes a gateway connection, protocol, or handler error.
pub struct GatewayError {
pub:
	code    int
	message string
	fatal   bool
}

// str formats the GatewayError including its WebSocket close code when non-zero.
pub fn (e GatewayError) str() string {
	return if e.code != 0 {
		'Gateway error (${e.code}): ${e.message}'
	} else {
		'Gateway error: ${e.message}'
	}
}

// GatewayInvalidSession represents the resumability flag from an OP 9 INVALID_SESSION frame.
pub struct GatewayInvalidSession {
pub:
	resumable bool
}

// GatewayHeartbeatAck represents an OP 11 HEARTBEAT_ACK frame.
pub struct GatewayHeartbeatAck {
pub:
	op int
}

// GatewayReconnect represents an OP 7 RECONNECT frame.
pub struct GatewayReconnect {
pub:
	op int
}

// GatewaySessionStartLimit describes the bot's remaining IDENTIFY session quota.
pub struct GatewaySessionStartLimit {
pub:
	total           int
	remaining       int
	reset_after     int
	max_concurrency int
}

// GatewayBotInfo holds the full /gateway/bot response including session start limits.
pub struct GatewayBotInfo {
pub:
	url                 string
	shards              int
	session_start_limit GatewaySessionStartLimit
}

// GatewayDispatchHandler handles raw decoded OP 0 DISPATCH events.
pub type GatewayDispatchHandler = fn (GatewayDispatch) !

// GatewayErrorHandler handles GatewayError notifications.
pub type GatewayErrorHandler = fn (GatewayError)

// GatewayTask is a queued unit of work executed by the gateway dispatch worker pool.
pub type GatewayTask = fn ()

// decode_gateway_dispatch decodes a raw JSON frame and verifies it is an OP 0 DISPATCH payload.
pub fn decode_gateway_dispatch(raw string) !GatewayDispatch {
	payload := json2.decode[GatewayPayload](raw) or {
		return error('Invalid Gateway payload: ${err}')
	}
	if payload.op != 0 {
		return error('Gateway payload is not a DISPATCH event')
	}
	return GatewayDispatch{
		op:       payload.op
		event:    payload.t or { '' }
		sequence: payload.s
		data:     payload.d
	}
}

// gateway_identify_payload serializes an OP 2 IDENTIFY Gateway JSON frame.
pub fn gateway_identify_payload(token string, intents u32, properties GatewayIdentifyProperties) string {
	identify := GatewayIdentify{
		token:      token
		intents:    intents
		properties: properties
	}
	return '{"op":2,"d":${json2.encode(identify)}}'
}

// gateway_resume_payload serializes an OP 6 RESUME Gateway JSON frame.
pub fn gateway_resume_payload(token string, session_id string, sequence int) string {
	resume := GatewayResume{
		token:      token
		session_id: session_id
		seq:        sequence
	}
	return '{"op":6,"d":${json2.encode(resume)}}'
}

// gateway_heartbeat_payload serializes an OP 1 HEARTBEAT Gateway JSON frame.
pub fn gateway_heartbeat_payload(sequence ?int) string {
	return if seq := sequence {
		'{"op":1,"d":${seq}}'
	} else {
		'{"op":1,"d":null}'
	}
}

// gateway_opcode extracts the opcode integer from a raw Gateway JSON frame.
pub fn gateway_opcode(raw string) !int {
	payload := json2.decode[GatewayPayload](raw) or {
		return error('Invalid Gateway payload: ${err}')
	}
	return payload.op
}

// gateway_heartbeat_interval parses and validates the heartbeat_interval from an OP 10 HELLO frame.
pub fn gateway_heartbeat_interval(raw string) !int {
	payload := json2.decode[GatewayPayload](raw) or {
		return error('Invalid Gateway HELLO payload: ${err}')
	}
	if payload.op != 10 {
		return error('Gateway payload is not HELLO')
	}
	hello := json2.decode[GatewayHello](payload.d.json_str()) or {
		return error('Invalid Gateway HELLO data: ${err}')
	}
	if hello.heartbeat_interval <= 0 {
		return error('Gateway HELLO has invalid heartbeat interval')
	}
	return hello.heartbeat_interval
}

// gateway_presence_payload serializes an OP 3 PRESENCE_UPDATE Gateway JSON frame.
pub fn gateway_presence_payload(presence PresenceUpdateParams) string {
	since_json := if since := presence.since { '${since}' } else { 'null' }
	mut activities_json := []string{}
	for act in presence.activities {
		url_part := if url := act.url { ',"url":${json2.encode(url)}' } else { '' }
		activities_json << '{"name":${json2.encode(act.name)},"type":${act.activity_type}${url_part}}'
	}
	return '{"op":3,"d":{"since":${since_json},"activities":[${activities_json.join(',')}],"status":"${presence.status.str()}","afk":${presence.afk}}}'
}
