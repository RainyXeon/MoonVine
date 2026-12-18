module libavutil

pub fn version() u32 {
	return C.avutil_version()
}

pub fn version_info() string {
	ptr := C.av_version_info()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn configuration() string {
	ptr := C.avutil_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn silence_logs() {
	C.av_log_set_level(av_log_quiet)
}

pub fn set_log_level(level i32) {
	C.av_log_set_level(level)
}

pub fn get_log_level() i32 {
	return C.av_log_get_level()
}

pub fn strerror(errnum i32) string {
	mut buf := [128]char{}
	C.av_strerror(errnum, &buf[0], 128)
	return unsafe { cstring_to_vstring(&buf[0]) }
}

pub fn check_err(code i32, context string) ! {
	if code < 0 {
		return error('${context}: ${strerror(code)} (${code})')
	}
}

pub fn rational(num i32, den i32) C.AVRational {
	return C.AVRational{
		num: num
		den: den
	}
}

pub fn rescale_q(ts i64, src_tb C.AVRational, dst_tb C.AVRational) i64 {
	return C.av_rescale_q(ts, src_tb, dst_tb)
}

pub fn sample_fmt_name(fmt AVSampleFormat) string {
	ptr := C.av_get_sample_fmt_name(fmt)
	if ptr == unsafe { nil } {
		return 'none'
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn parse_sample_fmt(name string) AVSampleFormat {
	return C.av_get_sample_fmt(&char(name.str))
}

pub fn bytes_per_sample(fmt AVSampleFormat) i32 {
	return C.av_get_bytes_per_sample(fmt)
}

pub fn sample_fmt_is_planar(fmt AVSampleFormat) bool {
	return C.av_sample_fmt_is_planar(fmt) != 0
}

pub fn samples_buffer_size(nb_channels i32, nb_samples i32, fmt AVSampleFormat, align i32) !i32 {
	size := C.av_samples_get_buffer_size(unsafe { nil }, nb_channels, nb_samples, fmt, align)
	check_err(size, 'av_samples_get_buffer_size')!
	return size
}

pub struct ChannelLayout {
pub mut:
	raw C.AVChannelLayout
}

pub fn channel_layout_default(nb_channels i32) ChannelLayout {
	mut layout := C.AVChannelLayout{}
	C.av_channel_layout_default(&layout, nb_channels)
	return ChannelLayout{
		raw: layout
	}
}

pub fn channel_layout_from_mask(mask u64) !ChannelLayout {
	mut layout := C.AVChannelLayout{}
	res := C.av_channel_layout_from_mask(&layout, mask)
	check_err(res, 'av_channel_layout_from_mask')!
	return ChannelLayout{
		raw: layout
	}
}

pub fn channel_layout_from_string(desc string) !ChannelLayout {
	mut layout := C.AVChannelLayout{}
	res := C.av_channel_layout_from_string(&layout, &char(desc.str))
	check_err(res, 'av_channel_layout_from_string')!
	return ChannelLayout{
		raw: layout
	}
}

pub fn (c &ChannelLayout) describe() string {
	mut buf := [64]char{}
	res := C.av_channel_layout_describe(&c.raw, &buf[0], 64)
	if res < 0 {
		return ''
	}
	return unsafe { cstring_to_vstring(&buf[0]) }
}

pub fn (c &ChannelLayout) is_valid() bool {
	return C.av_channel_layout_check(&c.raw) != 0
}

pub fn (c &ChannelLayout) equals(other &ChannelLayout) bool {
	return C.av_channel_layout_compare(&c.raw, &other.raw) == 0
}

pub fn (mut c ChannelLayout) uninit() {
	C.av_channel_layout_uninit(&c.raw)
}

pub struct Frame {
pub mut:
	ptr &C.AVFrame = unsafe { nil }
}

pub fn new_frame() !Frame {
	f := C.av_frame_alloc()
	if f == unsafe { nil } {
		return error('av_frame_alloc failed')
	}
	return Frame{
		ptr: f
	}
}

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

pub fn (f &Frame) data(plane int) &u8 {
	return C.vff_frame_data(f.ptr, i32(plane))
}

pub fn (f &Frame) linesize(plane int) int {
	return int(C.vff_frame_linesize(f.ptr, i32(plane)))
}

pub fn (f &Frame) nb_samples() int {
	return int(C.vff_frame_nb_samples(f.ptr))
}

pub fn (f &Frame) sample_rate() int {
	return int(C.vff_frame_sample_rate(f.ptr))
}

pub fn (f &Frame) channels() int {
	return int(C.vff_frame_channels(f.ptr))
}

pub fn (f &Frame) pts() i64 {
	return C.vff_frame_pts(f.ptr)
}

pub fn (mut f Frame) set_pts(pts i64) {
	C.vff_frame_set_pts(f.ptr, pts)
}

pub fn (mut f Frame) make_writable() ! {
	res := C.av_frame_make_writable(f.ptr)
	check_err(res, 'av_frame_make_writable')!
}

pub fn (mut f Frame) unref() {
	if f.ptr != unsafe { nil } {
		C.av_frame_unref(f.ptr)
	}
}

pub fn (mut f Frame) free() {
	if f.ptr != unsafe { nil } {
		C.av_frame_free(&f.ptr)
		f.ptr = unsafe { nil }
	}
}

pub struct AudioFifo {
pub mut:
	ptr &C.AVAudioFifo = unsafe { nil }
}

pub fn new_audio_fifo(fmt AVSampleFormat, channels i32, initial_samples i32) !AudioFifo {
	af := C.av_audio_fifo_alloc(fmt, channels, initial_samples)
	if af == unsafe { nil } {
		return error('av_audio_fifo_alloc failed')
	}
	return AudioFifo{
		ptr: af
	}
}

pub fn (a &AudioFifo) size() i32 {
	return C.av_audio_fifo_size(a.ptr)
}

pub fn (a &AudioFifo) space() i32 {
	return C.av_audio_fifo_space(a.ptr)
}

pub fn (mut a AudioFifo) write(data &voidptr, nb_samples i32) !i32 {
	written := C.av_audio_fifo_write(a.ptr, data, nb_samples)
	check_err(written, 'av_audio_fifo_write')!
	return written
}

pub fn (mut a AudioFifo) read(data &voidptr, nb_samples i32) !i32 {
	read_count := C.av_audio_fifo_read(a.ptr, data, nb_samples)
	check_err(read_count, 'av_audio_fifo_read')!
	return read_count
}

pub fn (mut a AudioFifo) drain(nb_samples i32) ! {
	res := C.av_audio_fifo_drain(a.ptr, nb_samples)
	check_err(res, 'av_audio_fifo_drain')!
}

pub fn (mut a AudioFifo) reset() {
	C.av_audio_fifo_reset(a.ptr)
}

pub fn (mut a AudioFifo) free() {
	if a.ptr != unsafe { nil } {
		C.av_audio_fifo_free(a.ptr)
		a.ptr = unsafe { nil }
	}
}
