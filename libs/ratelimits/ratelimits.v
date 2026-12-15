module ratelimits

import sync
import time

pub struct RateLimit {
pub mut:
	expires   i64
	remaining int
}

pub fn (rl RateLimit) is_expired(now_ms i64) bool {
	return now_ms >= rl.expires
}

pub fn (mut rl RateLimit) reset(limit int, window_ms i64, now_ms i64) {
	rl.remaining = limit
	rl.expires = now_ms + window_ms
}

pub fn (mut rl RateLimit) consume(limit int, window_ms i64, now_ms i64) bool {
	if rl.is_expired(now_ms) {
		rl.reset(limit, window_ms, now_ms)
	}
	if rl.remaining <= 0 {
		return false
	}
	rl.remaining--
	return true
}

pub fn (rl RateLimit) remaining_time_ms(now_ms i64) i64 {
	diff := rl.expires - now_ms
	return if diff > 0 { diff } else { 0 }
}

pub struct RateLimitCheck {
pub:
	limited     bool
	remaining   int
	retry_after i64 // milliseconds remaining until reset (0 if not limited)
	reset_at_ms i64
}

pub struct RateLimitConfig {
pub:
	limit     int = 1
	window_ms i64 = 5000
	sweep_ms  i64 = 30000
}

@[heap]
pub struct RateLimitManager {
pub:
	limit     int
	window_ms i64
	sweep_ms  i64
mut:
	buckets    map[string]RateLimit
	last_sweep i64
	mutex      sync.RwMutex
}

pub fn new_manager(cfg RateLimitConfig) &RateLimitManager {
	now := time.now().unix_milli()
	mut m := &RateLimitManager{
		limit:      if cfg.limit > 0 { cfg.limit } else { 1 }
		window_ms:  if cfg.window_ms > 0 { cfg.window_ms } else { 5000 }
		sweep_ms:   if cfg.sweep_ms > 0 { cfg.sweep_ms } else { 30000 }
		last_sweep: now
	}
	m.mutex.init()
	return m
}

// acquire checks if `key` is rate-limited; if not, it consumes 1 token and returns limited: false.
pub fn (mut m RateLimitManager) acquire(key string) RateLimitCheck {
	now := time.now().unix_milli()
	m.mutex.@lock()

	m.maybe_sweep(now)

	mut rl := m.buckets[key] or {
		RateLimit{
			expires:   now + m.window_ms
			remaining: m.limit
		}
	}

	allowed := rl.consume(m.limit, m.window_ms, now)
	m.buckets[key] = rl

	res := if !allowed {
		RateLimitCheck{
			limited:     true
			remaining:   0
			retry_after: rl.remaining_time_ms(now)
			reset_at_ms: rl.expires
		}
	} else {
		RateLimitCheck{
			limited:     false
			remaining:   rl.remaining
			retry_after: 0
			reset_at_ms: rl.expires
		}
	}

	m.mutex.unlock()
	return res
}

// peek inspects the bucket state concurrently under a read lock without consuming a token.
pub fn (mut m RateLimitManager) peek(key string) RateLimitCheck {
	now := time.now().unix_milli()
	m.mutex.rlock()

	rl := m.buckets[key] or {
		m.mutex.runlock()
		return RateLimitCheck{
			limited:     false
			remaining:   m.limit
			retry_after: 0
			reset_at_ms: now + m.window_ms
		}
	}

	res := if now >= rl.expires {
		RateLimitCheck{
			limited:     false
			remaining:   m.limit
			retry_after: 0
			reset_at_ms: now + m.window_ms
		}
	} else {
		RateLimitCheck{
			limited:     rl.remaining <= 0
			remaining:   rl.remaining
			retry_after: rl.remaining_time_ms(now)
			reset_at_ms: rl.expires
		}
	}

	m.mutex.runlock()
	return res
}

pub fn (mut m RateLimitManager) reset(key string) {
	m.mutex.@lock()
	m.buckets.delete(key)
	m.mutex.unlock()
}

pub fn (mut m RateLimitManager) clear() {
	m.mutex.@lock()
	unsafe { m.buckets.free() }
	m.buckets = map[string]RateLimit{}
	m.mutex.unlock()
}

// free releases all buckets, mutex resources, and the RateLimitManager allocation.
@[unsafe]
pub fn (mut m RateLimitManager) free() {
	m.mutex.@lock()
	unsafe { m.buckets.free() }
	m.mutex.unlock()
	m.mutex.destroy()
	unsafe { free(m) }
}

pub fn (mut m RateLimitManager) len() int {
	m.mutex.rlock()
	count := m.buckets.len
	m.mutex.runlock()
	return count
}

fn (mut m RateLimitManager) maybe_sweep(now_ms i64) {
	if now_ms - m.last_sweep < m.sweep_ms {
		return
	}
	m.last_sweep = now_ms
	mut expired_keys := []string{}
	defer {
		unsafe { expired_keys.free() }
	}
	for k, rl in m.buckets {
		if now_ms >= rl.expires {
			expired_keys << k.clone()
		}
	}
	for k in expired_keys {
		m.buckets.delete(k)
	}
}
