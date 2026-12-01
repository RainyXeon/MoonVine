module context

import sync

pub const default_max_cache_entries = 10_000

pub struct AppCache {
pub mut:
	prefix   FifoCache[string, string] = FifoCache[string, string]{}
	language FifoCache[string, string] = FifoCache[string, string]{}
	songnoti FifoCache[string, bool] = FifoCache[string, bool]{}
}

pub struct FifoCache[K, V] {
pub mut:
	data        map[K]V = map[K]V{}
	max_entries int     = default_max_cache_entries
	mutex       sync.RwMutex
}

pub fn (mut c FifoCache[K, V]) get(key K) ?V {
	c.mutex.@rlock()
	defer {
		c.mutex.runlock()
	}
	if val := c.data[key] {
		return val
	}
	return none
}

pub fn (mut c FifoCache[K, V]) set(key K, val V) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	limit := if c.max_entries > 0 { c.max_entries } else { default_max_cache_entries }
	if key !in c.data && c.data.len >= limit {
		for k, _ in c.data {
			c.data.delete(k)
			break
		}
	}
	c.data[key] = val
}

pub fn (mut c FifoCache[K, V]) delete(key K) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.data.delete(key)
}

pub fn (mut c FifoCache[K, V]) clear() {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.data.clear()
}
