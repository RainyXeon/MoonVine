module libavcodec

import libs.ffmpeg.libavutil

// CodecContext wraps an FFmpeg AVCodecContext encoder or decoder instance.
pub struct CodecContext {
pub mut:
	ptr &C.AVCodecContext = unsafe { nil }
}

// new_codec_context allocates a codec context initialized for codec.
pub fn new_codec_context(codec &C.AVCodec) !CodecContext {
	ctx := C.avcodec_alloc_context3(codec)
	if ctx == unsafe { nil } {
		return error('avcodec_alloc_context3 failed')
	}
	return CodecContext{
		ptr: ctx
	}
}

// apply_parameters copies codec parameters from a demuxed stream into this context.
pub fn (mut c CodecContext) apply_parameters(par &C.AVCodecParameters) ! {
	res := C.avcodec_parameters_to_context(c.ptr, par)
	libavutil.check_err(res, 'avcodec_parameters_to_context')!
}

// open opens the codec context using codec.
pub fn (mut c CodecContext) open(codec &C.AVCodec) ! {
	res := C.avcodec_open2(c.ptr, codec, unsafe { nil })
	libavutil.check_err(res, 'avcodec_open2')!
}

// is_open reports whether the underlying codec context has been opened.
pub fn (c &CodecContext) is_open() bool {
	return c.ptr != unsafe { nil } && C.avcodec_is_open(c.ptr) > 0
}

// sample_rate returns the configured audio sample rate in Hz.
pub fn (c &CodecContext) sample_rate() int {
	return int(C.vff_codec_ctx_sample_rate(c.ptr))
}

// channels returns the configured audio channel count.
pub fn (c &CodecContext) channels() int {
	return int(C.vff_codec_ctx_channels(c.ptr))
}

// sample_fmt returns the configured audio sample format.
pub fn (c &CodecContext) sample_fmt() libavutil.AVSampleFormat {
	return C.vff_codec_ctx_sample_fmt(c.ptr)
}

// frame_size returns the expected number of samples per channel in each audio frame.
pub fn (c &CodecContext) frame_size() int {
	return int(C.vff_codec_ctx_frame_size(c.ptr))
}

// flush clears internal codec buffers (for example after seeking).
pub fn (mut c CodecContext) flush() {
	if c.ptr != unsafe { nil } {
		C.avcodec_flush_buffers(c.ptr)
	}
}

// flush_encoder signals EOF to an encoder so remaining buffered packets can be drained.
pub fn (mut c CodecContext) flush_encoder() ! {
	res := C.avcodec_send_frame(c.ptr, unsafe { nil })
	if res == 0 || res == averror_eof {
		return
	}
	libavutil.check_err(res, 'avcodec_send_frame(flush)')!
}

// flush_decoder signals EOF to a decoder so remaining buffered frames can be drained.
pub fn (mut c CodecContext) flush_decoder() ! {
	res := C.avcodec_send_packet(c.ptr, unsafe { nil })
	if res == 0 || res == averror_eof {
		return
	}
	libavutil.check_err(res, 'avcodec_send_packet(flush)')!
}

// send_packet submits a compressed packet to the decoder; returns false on EAGAIN or EOF.
pub fn (mut c CodecContext) send_packet(pkt &Packet) !bool {
	res := C.avcodec_send_packet(c.ptr, pkt.ptr)
	if res == 0 {
		return true
	}
	if res == averror_eagain || res == averror_eof {
		return false
	}
	libavutil.check_err(res, 'avcodec_send_packet')!
	return false
}

// receive_frame retrieves the next decoded frame; returns false on EAGAIN or EOF.
pub fn (mut c CodecContext) receive_frame(mut frame libavutil.Frame) !bool {
	res := C.avcodec_receive_frame(c.ptr, frame.ptr)
	if res == 0 {
		return true
	}
	if res == averror_eagain || res == averror_eof {
		return false
	}
	libavutil.check_err(res, 'avcodec_receive_frame')!
	return false
}

// send_frame submits a raw frame to the encoder; returns false on EAGAIN or EOF.
pub fn (mut c CodecContext) send_frame(frame &libavutil.Frame) !bool {
	res := C.avcodec_send_frame(c.ptr, frame.ptr)
	if res == 0 {
		return true
	}
	if res == averror_eagain || res == averror_eof {
		return false
	}
	libavutil.check_err(res, 'avcodec_send_frame')!
	return false
}

// receive_packet retrieves the next encoded packet; returns false on EAGAIN or EOF.
pub fn (mut c CodecContext) receive_packet(mut pkt Packet) !bool {
	res := C.avcodec_receive_packet(c.ptr, pkt.ptr)
	if res == 0 {
		return true
	}
	if res == averror_eagain || res == averror_eof {
		return false
	}
	libavutil.check_err(res, 'avcodec_receive_packet')!
	return false
}

// copy_extradata_from copies codec extradata bytes from src into this context.
pub fn (mut c CodecContext) copy_extradata_from(src &CodecContext) ! {
	res := C.vff_codec_ctx_copy_extradata(c.ptr, src.ptr)
	libavutil.check_err(res, 'vff_codec_ctx_copy_extradata')!
}

// free releases the underlying AVCodecContext and sets ptr to nil.
pub fn (mut c CodecContext) free() {
	if c.ptr != unsafe { nil } {
		C.avcodec_free_context(&c.ptr)
		c.ptr = unsafe { nil }
	}
}
