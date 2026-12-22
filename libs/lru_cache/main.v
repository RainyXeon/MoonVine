module lru_cache

import sync

pub const default_max_cache_entries = 10_000
pub const unlimited_cache_entries = -1

pub struct Cache[K, V] {
pub mut:
	data        map[K]V = map[K]V{}
	max_entries int     = default_max_cache_entries
	mutex       sync.RwMutex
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

pub fn (mut c Cache[K, V]) keys() []K {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.data.keys()
}

pub fn (mut c Cache[K, V]) values() []V {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.data.values()
}

pub fn (mut c Cache[K, V]) key_filter(filter fn (key K) bool) [](K, V) {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}

	mut res := [][K.V]{}

	for k, v in c.data {
		if filter(k) {
			res << [k, v]
		}
	}

	return res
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
		c.data[key] = val
		return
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

pub fn (mut c Cache[K, V]) delete(key K) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.data.delete(key)
}

pub fn (mut c Cache[K, V]) clear() {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.data.clear()
}
