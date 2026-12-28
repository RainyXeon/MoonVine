module lunalink

import sync

// PlayerDataValue represents a custom value stored on a guild player's thread-safe data map.
pub type PlayerDataValue = string | int | i64 | f64 | bool

// SafeMap is a thread-safe generic key-value map protected by an RwMutex.
@[heap]
pub struct SafeMap[K, V] {
pub mut:
	data  map[K]V = map[K]V{}
	mutex sync.RwMutex
}

// len returns the number of entries in the map.
pub fn (mut m SafeMap[K, V]) len() int {
	m.mutex.rlock()
	defer {
		m.mutex.runlock()
	}
	return m.data.len
}

// has reports whether key exists in the map.
pub fn (mut m SafeMap[K, V]) has(key K) bool {
	m.mutex.rlock()
	defer {
		m.mutex.runlock()
	}
	return key in m.data
}

// get returns the value stored for key, or none if not present.
pub fn (mut m SafeMap[K, V]) get(key K) ?V {
	m.mutex.rlock()
	defer {
		m.mutex.runlock()
	}
	if val := m.data[key] {
		return val
	}
	return none
}

// set stores val under key.
pub fn (mut m SafeMap[K, V]) set(key K, val V) {
	m.mutex.@lock()
	defer {
		m.mutex.unlock()
	}
	m.data[key] = val
}

// delete removes key from the map.
pub fn (mut m SafeMap[K, V]) delete(key K) {
	m.mutex.@lock()
	defer {
		m.mutex.unlock()
	}
	m.data.delete(key)
}

// clear removes all entries from the map.
pub fn (mut m SafeMap[K, V]) clear() {
	m.mutex.@lock()
	defer {
		m.mutex.unlock()
	}
	m.data.clear()
}

// keys returns a snapshot slice of all keys currently in the map.
pub fn (mut m SafeMap[K, V]) keys() []K {
	m.mutex.rlock()
	defer {
		m.mutex.runlock()
	}
	return m.data.keys()
}

// values returns a snapshot slice of all values currently in the map.
pub fn (mut m SafeMap[K, V]) values() []V {
	m.mutex.rlock()
	defer {
		m.mutex.runlock()
	}
	return m.data.values()
}
