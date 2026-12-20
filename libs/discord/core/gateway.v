module core

import net.http
import net.websocket
import sync
import time

// default_gateway_workers is the default number of background workers handling dispatched gateway events.
pub const default_gateway_workers = 8

// default_gateway_queue_size is the default capacity of the gateway event dispatch queue.
pub const default_gateway_queue_size = 1024

// GatewayConnectionState tracks the lifecycle state of a Discord Gateway WebSocket session.
pub enum GatewayConnectionState {
	idle
	connecting
	awaiting_hello
	identifying
	ready
	resuming
	reconnecting
	closed
}

// GatewayClient manages a Discord Gateway connection, sequence tracking, heartbeating, and event dispatch.
@[heap]
pub struct GatewayClient {
pub mut:
	client              &Client
	state               GatewayConnectionState
	intents             u32
	last_sequence       int
	session_id          string
	resume_gateway_url  string
	heartbeat_interval  int
	heartbeat_tracker   HeartbeatTracker
	identify_properties GatewayIdentifyProperties
	last_presence       PresenceUpdateParams
	listener            &GatewayClientListener = unsafe { nil }
	reconnect_attempt   int
	write_mutex         sync.Mutex
	state_mutex         sync.RwMutex
}

// get_heartbeat_interval returns the current heartbeat interval in milliseconds.
pub fn (mut this GatewayClient) get_heartbeat_interval() int {
	this.state_mutex.rlock()
	defer {
		this.state_mutex.runlock()
	}
	return this.heartbeat_interval
}

// set_heartbeat_interval stores the gateway heartbeat interval in milliseconds.
pub fn (mut this GatewayClient) set_heartbeat_interval(interval int) {
	this.state_mutex.@lock()
	defer {
		this.state_mutex.unlock()
	}
	this.heartbeat_interval = interval
}

// ping returns the most recent measured gateway heartbeat latency in milliseconds, or -1 if unknown.
pub fn (mut this GatewayClient) ping() i64 {
	return this.heartbeat_tracker.get_latency()
}

// get_state returns the current GatewayConnectionState in a thread-safe manner.
pub fn (mut this GatewayClient) get_state() GatewayConnectionState {
	this.state_mutex.rlock()
	defer {
		this.state_mutex.runlock()
	}
	return this.state
}

// set_state updates the current GatewayConnectionState in a thread-safe manner.
pub fn (mut this GatewayClient) set_state(s GatewayConnectionState) {
	this.state_mutex.@lock()
	defer {
		this.state_mutex.unlock()
	}
	this.state = s
}

// get_sequence returns the latest gateway dispatch sequence number.
pub fn (mut this GatewayClient) get_sequence() int {
	this.state_mutex.rlock()
	defer {
		this.state_mutex.runlock()
	}
	return this.last_sequence
}

// set_sequence updates the latest gateway dispatch sequence number.
pub fn (mut this GatewayClient) set_sequence(seq int) {
	this.state_mutex.@lock()
	defer {
		this.state_mutex.unlock()
	}
	this.last_sequence = seq
}

// write_ws serializes and sends a text payload over the gateway WebSocket.
pub fn (mut this GatewayClient) write_ws(mut ws websocket.Client, data string) ! {
	this.write_mutex.@lock()
	defer {
		this.write_mutex.unlock()
	}
	ws.write_string(data)!
}

// new_gateway constructs a GatewayClient and initializes its listener for client and intents.
pub fn new_gateway(client &Client, intents u32) &GatewayClient {
	mut gw := &GatewayClient{
		client:              client
		intents:             intents
		identify_properties: GatewayIdentifyProperties{
			os:      'linux'
			browser: 'MoonVine_Discord_Internal_SDK'
			device:  'MoonVine_Discord_Internal_SDK'
		}
	}
	gw.listener = new_gateway_listener(gw, none)
	return gw
}

// fetch_gateway queries /gateway/bot for the Gateway WebSocket URL and recommended shard count.
pub fn (this &Client) fetch_gateway() !GatewayInfo {
	// Gateway discovery is on the startup critical path. Retry at the outer
	// reconnect loop instead of allowing HTTP's default five attempts here.
	request := http.FetchConfig{
		read_timeout:  10 * time.second
		write_timeout: 10 * time.second
		max_retries:   1
	}
	res := this.raw_request(.get, '/gateway/bot', request)!
	return decode_response[GatewayInfo](res)
}
