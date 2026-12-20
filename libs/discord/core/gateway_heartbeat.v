module core

import net.websocket
import sync

// HeartbeatTracker tracks gateway heartbeat timing, pending ACKs, and round-trip latency.
pub struct HeartbeatTracker {
pub mut:
	interval_ms       int
	last_heartbeat_at i64
	awaiting_ack      bool
	latency_ms        i64 = -1 // -1 until first OP 11 ACK is received
	mutex             sync.Mutex
}

// start resets tracker state and configures a positive heartbeat interval in milliseconds.
pub fn (mut tracker HeartbeatTracker) start(interval_ms int) ! {
	if interval_ms <= 0 {
		return error('Gateway heartbeat interval must be positive')
	}
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	tracker.interval_ms = interval_ms
	tracker.last_heartbeat_at = 0
	tracker.awaiting_ack = false
	tracker.latency_ms = -1
}

// is_awaiting_ack reports whether a sent heartbeat is still waiting for an OP 11 ACK.
pub fn (mut tracker HeartbeatTracker) is_awaiting_ack() bool {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	return tracker.awaiting_ack
}

// get_latency returns the last measured round-trip heartbeat latency in milliseconds, or -1 if unmeasured.
pub fn (mut tracker HeartbeatTracker) get_latency() i64 {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	return tracker.latency_ms
}

// heartbeat_due reports whether a heartbeat should be sent at timestamp now_ms.
pub fn (mut tracker HeartbeatTracker) heartbeat_due(now_ms i64) bool {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	return tracker.interval_ms > 0 && (tracker.last_heartbeat_at == 0
		|| now_ms - tracker.last_heartbeat_at >= tracker.interval_ms)
}

// mark_sent records that a heartbeat was transmitted at timestamp now_ms.
pub fn (mut tracker HeartbeatTracker) mark_sent(now_ms i64) {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	tracker.last_heartbeat_at = now_ms
	tracker.awaiting_ack = true
}

// acknowledge records an OP 11 ACK at timestamp now_ms and updates measured latency.
pub fn (mut tracker HeartbeatTracker) acknowledge(now_ms i64) {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	if tracker.last_heartbeat_at > 0 {
		tracker.latency_ms = now_ms - tracker.last_heartbeat_at
	}
	tracker.awaiting_ack = false
}

// heartbeat sends an OP 1 heartbeat if due and fails if the prior heartbeat was never acknowledged.
pub fn (mut tracker HeartbeatTracker) heartbeat(mut gw GatewayClient, mut ws websocket.Client, sequence ?int, now_ms i64) !bool {
	tracker.mutex.@lock()
	due := tracker.interval_ms > 0 && (tracker.last_heartbeat_at == 0
		|| now_ms - tracker.last_heartbeat_at >= tracker.interval_ms)
	if !due {
		tracker.mutex.unlock()
		return false
	}
	if tracker.awaiting_ack {
		tracker.mutex.unlock()
		return error('Gateway heartbeat ACK was not received before the next heartbeat')
	}
	tracker.mutex.unlock()

	gw.write_ws(mut ws, gateway_heartbeat_payload(sequence))!
	tracker.mark_sent(now_ms)
	return true
}
