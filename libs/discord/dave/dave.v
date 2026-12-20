module dave

fn noop_log_sink(_severity LoggingSeverity, _file &char, _line i32, _message &char) {}

// silence_logs suppresses log output emitted by the underlying libdave C library.
pub fn silence_logs() {
	C.daveSetLogSinkCallback(noop_log_sink)
}

// set_log_sink registers callback to receive log messages emitted by libdave.
pub fn set_log_sink(callback DAVELogSinkCallback) {
	C.daveSetLogSinkCallback(callback)
}

fn copy_owned_bytes(raw_ptr &u8, length uint) []u8 {
	if isnil(raw_ptr) || length == 0 {
		return []u8{}
	}
	defer {
		C.daveFree(raw_ptr)
	}
	mut out := []u8{len: int(length)}
	unsafe {
		vmemcpy(out.data, raw_ptr, int(length))
	}
	return out
}
