module libavutil

// Frame wraps an FFmpeg AVFrame handle.
pub struct Frame {
pub mut:
	ptr &C.AVFrame = unsafe { nil }
}

// new_frame allocates an empty AVFrame handle.
pub fn new_frame() !Frame {
	f := C.av_frame_alloc()
	if f == unsafe { nil } {
		return error('av_frame_alloc failed')
	}
	return Frame{
		ptr: f
	}
}

// new_audio_frame allocates an AVFrame backed by a sample buffer with the given audio format.
pub fn new_audio_frame(nb_samples i32, sample_rate i32, fmt AVSampleFormat, nb_channels i32) !Frame {
	mut frame := new_frame()!
	C.vff_frame_setup_audio(frame.ptr, nb_samples, sample_rate, fmt, nb_channels)
	res := C.av_frame_get_buffer(frame.ptr, 0)
	check_err(res, 'av_frame_get_buffer') or {
		frame.free()
		return err
	}
	return frame
}

// data returns the raw data pointer for the given plane index.
pub fn (f &Frame) data(plane int) &u8 {
	return C.vff_frame_data(f.ptr, i32(plane))
}

// linesize returns the byte stride of the given plane index.
pub fn (f &Frame) linesize(plane int) int {
	return int(C.vff_frame_linesize(f.ptr, i32(plane)))
}

// nb_samples returns the number of audio samples per channel in the frame.
pub fn (f &Frame) nb_samples() int {
	return int(C.vff_frame_nb_samples(f.ptr))
}

// sample_rate returns the audio sample rate in Hz stored on the frame.
pub fn (f &Frame) sample_rate() int {
	return int(C.vff_frame_sample_rate(f.ptr))
}

// channels returns the number of audio channels stored on the frame.
pub fn (f &Frame) channels() int {
	return int(C.vff_frame_channels(f.ptr))
}

// pts returns the frame's presentation timestamp.
pub fn (f &Frame) pts() i64 {
	return C.vff_frame_pts(f.ptr)
}

// set_pts sets the frame's presentation timestamp.
pub fn (mut f Frame) set_pts(pts i64) {
	C.vff_frame_set_pts(f.ptr, pts)
}

// make_writable ensures the frame's backing buffers are uniquely owned and writable.
pub fn (mut f Frame) make_writable() ! {
	res := C.av_frame_make_writable(f.ptr)
	check_err(res, 'av_frame_make_writable')!
}

// unref releases all buffer references held by the frame without freeing the AVFrame itself.
pub fn (mut f Frame) unref() {
	if f.ptr != unsafe { nil } {
		C.av_frame_unref(f.ptr)
	}
}

// free releases the underlying AVFrame and sets ptr to nil.
pub fn (mut f Frame) free() {
	if f.ptr != unsafe { nil } {
		C.av_frame_free(&f.ptr)
		f.ptr = unsafe { nil }
	}
}
