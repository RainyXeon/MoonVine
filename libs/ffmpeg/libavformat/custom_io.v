module libavformat

// CustomIO wraps an FFmpeg AVIOContext backed by caller-supplied read, write, and seek callbacks.
pub struct CustomIO {
pub mut:
	ptr &C.AVIOContext = unsafe { nil }
}

// new_custom_io allocates a CustomIO context with a buffer of buffer_size bytes.
pub fn new_custom_io(
	buffer_size int,
	opaque voidptr,
	read_fn AvioReadPacketFn,
	write_fn AvioWritePacketFn,
	seek_fn AvioSeekFn
) !CustomIO {
	buf := unsafe { &u8(C.av_malloc(uint(buffer_size))) }
	if buf == unsafe { nil } {
		return error('av_malloc for AVIO buffer failed')
	}
	write_flag := if write_fn != unsafe { nil } { i32(1) } else { i32(0) }
	avio := C.avio_alloc_context(buf, i32(buffer_size), write_flag, opaque, read_fn, write_fn,
		seek_fn)
	if avio == unsafe { nil } {
		C.av_free(buf)
		return error('avio_alloc_context failed')
	}
	return CustomIO{
		ptr: avio
	}
}

// free releases the underlying AVIOContext and sets ptr to nil.
pub fn (mut io CustomIO) free() {
	if io.ptr != unsafe { nil } {
		C.avio_context_free(&io.ptr)
		io.ptr = unsafe { nil }
	}
}
