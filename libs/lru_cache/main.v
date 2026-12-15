module lru_cache

import sync

pub const default_max_cache_entries = 10_000
pub const unlimited_cache_entries = -1

pub struct Cache[K, V] {
pub mut:
	data        map[K]V = map[K]V{}
	max_entries int     = default_max_cache_entries
	mutex       sync.RwMutex
	on_free     ?fn (val V)
}

pub fn (mut c Cache[K, V]) len() int {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.data.len
}

pub fn (mut c Cache[K, V]) reduce[U](initial U, callback fn (acc U, key K, val V) U) U {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	mut acc := initial
	for k, v in c.data {
		acc = callback(acc, k, v)
	}
	return acc
}

pub fn (mut c Cache[K, V]) get(key K) ?V {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	if val := c.data[key] {
		// Only reorder LRU insertion order when eviction is enabled
		if c.max_entries >= 0 {
			c.data.delete(key)
			c.data[key] = val
		}
		return val
	}
	return none
}

pub fn (mut c Cache[K, V]) set(key K, val V) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}

	if c.max_entries < 0 {
		if key in c.data {
			if free_cb := c.on_free {
				if old_val := c.data[key] {
					free_cb(old_val)
				}
			}
			c.data.delete(key)
		}
		c.data[key] = val
		return
	}

	limit := if c.max_entries > 0 { c.max_entries } else { default_max_cache_entries }

	if key in c.data {
		if free_cb := c.on_free {
			if old_val := c.data[key] {
				free_cb(old_val)
			}
		}
		c.data.delete(key)
	} else if c.data.len >= limit {
		for k, old_val in c.data {
			if free_cb := c.on_free {
				free_cb(old_val)
			}
			c.data.delete(k)
			break
		}
	}
	c.data[key] = val
}

// update mutates an existing cached entry in place without triggering `on_free`.
pub fn (mut c Cache[K, V]) update(key K, callback fn (mut val V)) bool {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	if mut val := c.data[key] {
		callback(mut val)
		if c.max_entries >= 0 {
			c.data.delete(key)
		}
		c.data[key] = val
		return true
	}
	return false
}

pub fn (mut c Cache[K, V]) delete(key K) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	if free_cb := c.on_free {
		if old_val := c.data[key] {
			free_cb(old_val)
		}
	}
	c.data.delete(key)
}

pub fn (mut c Cache[K, V]) clear() {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	if free_cb := c.on_free {
		for _, val in c.data {
			free_cb(val)
		}
	}
	unsafe { c.data.free() }
	c.data = map[K]V{}
}

// free releases all entries, map buffers, and mutex resources owned by the cache.
@[unsafe]
pub fn (mut c Cache[K, V]) free() {
	c.clear()
	c.mutex.@lock()
	unsafe { c.data.free() }
	c.mutex.unlock()
	c.mutex.destroy()
}
