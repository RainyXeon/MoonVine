module libavcodec

import libs.ffmpeg.libavutil

pub fn version() u32 {
	return C.avcodec_version()
}

pub fn configuration() string {
	ptr := C.avcodec_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn codec_id_name(id AVCodecID) string {
	ptr := C.avcodec_get_name(id)
	if ptr == unsafe { nil } {
		return 'unknown'
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn codec_name(codec &C.AVCodec) string {
	ptr := C.vff_codec_name(codec)
	if ptr == unsafe { nil } {
		return 'unknown'
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn find_decoder(id AVCodecID) ?&C.AVCodec {
	codec := C.avcodec_find_decoder(id)
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

pub fn find_decoder_by_name(name string) ?&C.AVCodec {
	codec := C.avcodec_find_decoder_by_name(&char(name.str))
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

pub fn find_encoder(id AVCodecID) ?&C.AVCodec {
	codec := C.avcodec_find_encoder(id)
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

pub fn find_encoder_by_name(name string) ?&C.AVCodec {
	codec := C.avcodec_find_encoder_by_name(&char(name.str))
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

pub struct Packet {
pub mut:
	ptr &C.AVPacket = unsafe { nil }
}

pub fn new_packet() !Packet {
	pkt := C.av_packet_alloc()
	if pkt == unsafe { nil } {
		return error('av_packet_alloc failed')
	}
	return Packet{
		ptr: pkt
	}
}

pub fn (p &Packet) data() &u8 {
	return C.vff_packet_data(p.ptr)
}

pub fn (p &Packet) size() int {
	return int(C.vff_packet_size(p.ptr))
}

pub fn (p &Packet) pts() i64 {
	return C.vff_packet_pts(p.ptr)
}

pub fn (mut p Packet) set_pts(pts i64) {
	C.vff_packet_set_pts(p.ptr, pts)
}

pub fn (p &Packet) dts() i64 {
	return C.vff_packet_dts(p.ptr)
}

pub fn (mut p Packet) set_dts(dts i64) {
	C.vff_packet_set_dts(p.ptr, dts)
}

pub fn (p &Packet) duration() i64 {
	return C.vff_packet_duration(p.ptr)
}

pub fn (mut p Packet) set_duration(duration i64) {
	C.vff_packet_set_duration(p.ptr, duration)
}

pub fn (p &Packet) stream_index() int {
	return int(C.vff_packet_stream_index(p.ptr))
}

pub fn (mut p Packet) set_stream_index(idx int) {
	C.vff_packet_set_stream_index(p.ptr, i32(idx))
}

pub fn (p &Packet) bytes() []u8 {
	sz := p.size()
	ptr := p.data()
	if ptr == unsafe { nil } || sz <= 0 {
		return []u8{}
	}
	mut out := []u8{len: sz}
	unsafe {
		C.memcpy(out.data, ptr, uint(sz))
	}
	return out
}

pub fn (mut p Packet) set_bytes(buf []u8) ! {
	p.unref()
	res := C.av_new_packet(p.ptr, i32(buf.len))
	libavutil.check_err(res, 'av_new_packet')!
	if buf.len > 0 {
		unsafe {
			C.memcpy(p.data(), buf.data, uint(buf.len))
		}
	}
}

pub fn (mut p Packet) unref() {
	if p.ptr != unsafe { nil } {
		C.av_packet_unref(p.ptr)
	}
}

pub fn (mut p Packet) free() {
	if p.ptr != unsafe { nil } {
		C.av_packet_free(&p.ptr)
		p.ptr = unsafe { nil }
	}
}

pub struct CodecContext {
pub mut:
	ptr &C.AVCodecContext = unsafe { nil }
}

pub fn new_codec_context(codec &C.AVCodec) !CodecContext {
	ctx := C.avcodec_alloc_context3(codec)
	if ctx == unsafe { nil } {
		return error('avcodec_alloc_context3 failed')
	}
	return CodecContext{
		ptr: ctx
	}
}

pub fn (mut c CodecContext) apply_parameters(par &C.AVCodecParameters) ! {
	res := C.avcodec_parameters_to_context(c.ptr, par)
	libavutil.check_err(res, 'avcodec_parameters_to_context')!
}

pub fn (mut c CodecContext) open(codec &C.AVCodec) ! {
	res := C.avcodec_open2(c.ptr, codec, unsafe { nil })
	libavutil.check_err(res, 'avcodec_open2')!
}

pub fn (c &CodecContext) is_open() bool {
	return c.ptr != unsafe { nil } && C.avcodec_is_open(c.ptr) > 0
}

pub fn (c &CodecContext) sample_rate() int {
	return int(C.vff_codec_ctx_sample_rate(c.ptr))
}

pub fn (c &CodecContext) channels() int {
	return int(C.vff_codec_ctx_channels(c.ptr))
}

pub fn (c &CodecContext) sample_fmt() libavutil.AVSampleFormat {
	return C.vff_codec_ctx_sample_fmt(c.ptr)
}

pub fn (c &CodecContext) frame_size() int {
	return int(C.vff_codec_ctx_frame_size(c.ptr))
}

pub fn (mut c CodecContext) flush() {
	if c.ptr != unsafe { nil } {
		C.avcodec_flush_buffers(c.ptr)
	}
}

pub fn (mut c CodecContext) flush_encoder() ! {
	res := C.avcodec_send_frame(c.ptr, unsafe { nil })
	if res == 0 || res == averror_eof {
		return
	}
	libavutil.check_err(res, 'avcodec_send_frame(flush)')!
}

pub fn (mut c CodecContext) flush_decoder() ! {
	res := C.avcodec_send_packet(c.ptr, unsafe { nil })
	if res == 0 || res == averror_eof {
		return
	}
	libavutil.check_err(res, 'avcodec_send_packet(flush)')!
}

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

pub fn (mut c CodecContext) copy_extradata_from(src &CodecContext) ! {
	res := C.vff_codec_ctx_copy_extradata(c.ptr, src.ptr)
	libavutil.check_err(res, 'vff_codec_ctx_copy_extradata')!
}

pub fn (mut c CodecContext) free() {
	if c.ptr != unsafe { nil } {
		C.avcodec_free_context(&c.ptr)
		c.ptr = unsafe { nil }
	}
}

// new_opus_encoder creates and opens a 48 kHz stereo libopus encoder (960 samples = 20 ms Discord voice frame).
pub fn new_opus_encoder(bit_rate i64) !CodecContext {
	encoder := find_encoder_by_name('libopus') or {
		find_encoder(.opus) or { return error('no opus encoder found in libavcodec') }
	}
	mut ctx := new_codec_context(encoder)!
	setup_res := C.vff_codec_ctx_setup_audio_encoder(ctx.ptr, .s16, 48000, 2, bit_rate)
	libavutil.check_err(setup_res, 'vff_codec_ctx_setup_audio_encoder') or {
		ctx.free()
		return err
	}
	ctx.open(encoder) or {
		ctx.free()
		return err
	}
	return ctx
}

pub fn new_opus_decoder_from(enc &CodecContext) !CodecContext {
	decoder := find_decoder_by_name('libopus') or {
		find_decoder(.opus) or { return error('no opus decoder found in libavcodec') }
	}
	mut ctx := new_codec_context(decoder)!
	setup_res := C.vff_codec_ctx_setup_audio_decoder(ctx.ptr, .s16, 48000, 2)
	libavutil.check_err(setup_res, 'vff_codec_ctx_setup_audio_decoder') or {
		ctx.free()
		return err
	}
	ctx.copy_extradata_from(enc) or {
		ctx.free()
		return err
	}
	ctx.open(decoder) or {
		ctx.free()
		return err
	}
	return ctx
}

// new_opus_decoder creates and opens a 48 kHz stereo libopus decoder.
pub fn new_opus_decoder() !CodecContext {
	decoder := find_decoder_by_name('libopus') or {
		find_decoder(.opus) or { return error('no opus decoder found in libavcodec') }
	}
	mut ctx := new_codec_context(decoder)!
	setup_res := C.vff_codec_ctx_setup_audio_decoder(ctx.ptr, .s16, 48000, 2)
	libavutil.check_err(setup_res, 'vff_codec_ctx_setup_audio_decoder') or {
		ctx.free()
		return err
	}
	ctx.open(decoder) or {
		ctx.free()
		return err
	}
	return ctx
}
