module context

import sync

pub const default_max_cache_entries = 10_000

pub struct AppCache {
pub mut:
	prefix        LruCache[string, string] = LruCache[string, string]{}
	language      LruCache[string, string] = LruCache[string, string]{}
	songnoti      LruCache[string, bool]   = LruCache[string, bool]{}
	guild_premium LruCache[string, bool]   = LruCache[string, bool]{}
	premium       LruCache[string, bool]   = LruCache[string, bool]{}
}

pub struct LruCache[K, V] {
pub mut:
	data        map[K]V = map[K]V{}
	max_entries int     = default_max_cache_entries
	mutex       sync.RwMutex
}

pub fn (mut c LruCache[K, V]) get(key K) ?V {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	if val := c.data[key] {
		// Move key to the end (most recently used)
		c.data.delete(key)
		c.data[key] = val
		return val
	}
	return none
}

pub fn (mut c LruCache[K, V]) set(key K, val V) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	limit := if c.max_entries > 0 { c.max_entries } else { default_max_cache_entries }

	if key in c.data {
		c.data.delete(key)
	} else if c.data.len >= limit {
		for k, _ in c.data {
			c.data.delete(k)
			break
		}
	}
	c.data[key] = val
}

pub fn (mut c LruCache[K, V]) delete(key K) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.data.delete(key)
}

pub fn (mut c LruCache[K, V]) clear() {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.data.clear()
}