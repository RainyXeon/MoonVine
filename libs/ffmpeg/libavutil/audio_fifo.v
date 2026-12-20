module libavutil

// AudioFifo wraps FFmpeg's AVAudioFifo sample ring buffer.
pub struct AudioFifo {
pub mut:
	ptr &C.AVAudioFifo = unsafe { nil }
}

// new_audio_fifo allocates an audio FIFO buffer for the given sample format, channel count, and initial capacity.
pub fn new_audio_fifo(fmt AVSampleFormat, channels i32, initial_samples i32) !AudioFifo {
	af := C.av_audio_fifo_alloc(fmt, channels, initial_samples)
	if af == unsafe { nil } {
		return error('av_audio_fifo_alloc failed')
	}
	return AudioFifo{
		ptr: af
	}
}

// size returns the number of samples per channel currently stored in the FIFO.
pub fn (a &AudioFifo) size() i32 {
	return C.av_audio_fifo_size(a.ptr)
}

// space returns the number of additional samples per channel available before reallocation.
pub fn (a &AudioFifo) space() i32 {
	return C.av_audio_fifo_space(a.ptr)
}

// write appends nb_samples per channel from data into the FIFO and returns the count written.
pub fn (mut a AudioFifo) write(data &voidptr, nb_samples i32) !i32 {
	written := C.av_audio_fifo_write(a.ptr, data, nb_samples)
	check_err(written, 'av_audio_fifo_write')!
	return written
}

// read removes up to nb_samples per channel from the FIFO into data and returns the count read.
pub fn (mut a AudioFifo) read(data &voidptr, nb_samples i32) !i32 {
	read_count := C.av_audio_fifo_read(a.ptr, data, nb_samples)
	check_err(read_count, 'av_audio_fifo_read')!
	return read_count
}

// drain discards nb_samples per channel from the front of the FIFO.
pub fn (mut a AudioFifo) drain(nb_samples i32) ! {
	res := C.av_audio_fifo_drain(a.ptr, nb_samples)
	check_err(res, 'av_audio_fifo_drain')!
}

// reset clears all buffered samples from the FIFO.
pub fn (mut a AudioFifo) reset() {
	C.av_audio_fifo_reset(a.ptr)
}

// free releases the underlying AVAudioFifo and sets ptr to nil.
pub fn (mut a AudioFifo) free() {
	if a.ptr != unsafe { nil } {
		C.av_audio_fifo_free(a.ptr)
		a.ptr = unsafe { nil }
	}
}
