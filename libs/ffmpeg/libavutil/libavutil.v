module libavutil

// version returns the packed libavutil library version number.
pub fn version() u32 {
	return C.avutil_version()
}

// version_info returns the human-readable FFmpeg version string.
pub fn version_info() string {
	ptr := C.av_version_info()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// configuration returns the compile-time build configuration string for libavutil.
pub fn configuration() string {
	ptr := C.avutil_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// silence_logs sets the FFmpeg log level to av_log_quiet.
pub fn silence_logs() {
	C.av_log_set_level(av_log_quiet)
}

// set_log_level sets the global FFmpeg log verbosity level.
pub fn set_log_level(level i32) {
	C.av_log_set_level(level)
}

// get_log_level returns the current global FFmpeg log verbosity level.
pub fn get_log_level() i32 {
	return C.av_log_get_level()
}

// strerror formats an FFmpeg negative error code into a human-readable message.
pub fn strerror(errnum i32) string {
	mut buf := [128]char{}
	C.av_strerror(errnum, &buf[0], 128)
	return unsafe { cstring_to_vstring(&buf[0]) }
}

// check_err returns a formatted error containing context if code is negative.
pub fn check_err(code i32, context string) ! {
	if code < 0 {
		return error('${context}: ${strerror(code)} (${code})')
	}
}

// rational constructs a C.AVRational fraction with numerator num and denominator den.
pub fn rational(num i32, den i32) C.AVRational {
	return C.AVRational{
		num: num
		den: den
	}
}

// rescale_q rescales timestamp ts from time base src_tb to time base dst_tb.
pub fn rescale_q(ts i64, src_tb C.AVRational, dst_tb C.AVRational) i64 {
	return C.av_rescale_q(ts, src_tb, dst_tb)
}

// sample_fmt_name returns the canonical name of sample format fmt, or "none" if unknown.
pub fn sample_fmt_name(fmt AVSampleFormat) string {
	ptr := C.av_get_sample_fmt_name(fmt)
	if ptr == unsafe { nil } {
		return 'none'
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// parse_sample_fmt parses a sample format name into its AVSampleFormat value.
pub fn parse_sample_fmt(name string) AVSampleFormat {
	return C.av_get_sample_fmt(&char(name.str))
}

// bytes_per_sample returns the storage size in bytes of a single sample for fmt.
pub fn bytes_per_sample(fmt AVSampleFormat) i32 {
	return C.av_get_bytes_per_sample(fmt)
}

// sample_fmt_is_planar reports whether sample format fmt stores channels in separate planes.
pub fn sample_fmt_is_planar(fmt AVSampleFormat) bool {
	return C.av_sample_fmt_is_planar(fmt) != 0
}

// samples_buffer_size computes the required buffer size in bytes for the given audio buffer parameters.
pub fn samples_buffer_size(nb_channels i32, nb_samples i32, fmt AVSampleFormat, align i32) !i32 {
	size := C.av_samples_get_buffer_size(unsafe { nil }, nb_channels, nb_samples, fmt, align)
	check_err(size, 'av_samples_get_buffer_size')!
	return size
}
