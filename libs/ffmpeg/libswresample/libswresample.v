module libswresample

import libs.ffmpeg.libavutil

// version returns the packed libswresample library version number.
pub fn version() u32 {
	return C.swresample_version()
}

// configuration returns the compile-time build configuration string for libswresample.
pub fn configuration() string {
	ptr := C.swresample_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// Resampler wraps an FFmpeg SwrContext audio resampler and format converter.
pub struct Resampler {
pub mut:
	ptr &C.SwrContext = unsafe { nil }
}

// new_resampler allocates and initializes a Resampler converting between the given audio formats.
pub fn new_resampler(
	out_channels i32,
	out_fmt libavutil.AVSampleFormat,
	out_rate i32,
	in_channels i32,
	in_fmt libavutil.AVSampleFormat,
	in_rate i32
) !Resampler {
	mut ctx := &C.SwrContext(unsafe { nil })
	alloc_res := C.vff_swr_alloc_set_opts(&ctx, out_channels, out_fmt, out_rate, in_channels,
		in_fmt, in_rate)
	libavutil.check_err(alloc_res, 'swr_alloc_set_opts2')!

	init_res := C.swr_init(ctx)
	libavutil.check_err(init_res, 'swr_init') or {
		C.swr_free(&ctx)
		return err
	}

	return Resampler{
		ptr: ctx
	}
}

// is_initialized reports whether the underlying SwrContext is initialized and ready to convert.
pub fn (r &Resampler) is_initialized() bool {
	return r.ptr != unsafe { nil } && C.swr_is_initialized(r.ptr) > 0
}

// out_samples returns an upper bound on output samples produced for in_samples input samples.
pub fn (r &Resampler) out_samples(in_samples i32) !i32 {
	count := C.swr_get_out_samples(r.ptr, in_samples)
	libavutil.check_err(count, 'swr_get_out_samples')!
	return count
}

// delay returns the buffered delay in the resampler expressed in the given time base.
pub fn (r &Resampler) delay(base i64) i64 {
	return C.swr_get_delay(r.ptr, base)
}

// convert resamples in_frame into out_frame and returns the number of samples written per channel.
pub fn (mut r Resampler) convert(mut out_frame libavutil.Frame, in_frame &libavutil.Frame) !i32 {
	written := C.vff_swr_convert_frame_buffers(r.ptr, out_frame.ptr, in_frame.ptr)
	libavutil.check_err(written, 'swr_convert')!
	return written
}

// flush drains any remaining buffered samples in the resampler into out_frame.
pub fn (mut r Resampler) flush(mut out_frame libavutil.Frame) !i32 {
	written := C.vff_swr_convert_frame_buffers(r.ptr, out_frame.ptr, unsafe { nil })
	libavutil.check_err(written, 'swr_convert (flush)')!
	return written
}

// close closes the resampler context without freeing its handle.
pub fn (mut r Resampler) close() {
	if r.ptr != unsafe { nil } {
		C.swr_close(r.ptr)
	}
}

// free releases the underlying SwrContext and sets ptr to nil.
pub fn (mut r Resampler) free() {
	if r.ptr != unsafe { nil } {
		C.swr_free(&r.ptr)
		r.ptr = unsafe { nil }
	}
}
