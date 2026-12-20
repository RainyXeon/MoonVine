module libavformat

import libs.ffmpeg.libavutil
import libs.ffmpeg.libavcodec

pub fn version() u32 {
	return C.avformat_version()
}

pub fn configuration() string {
	ptr := C.avformat_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

pub fn network_init() ! {
	res := C.avformat_network_init()
	libavutil.check_err(res, 'avformat_network_init')!
}

pub fn network_deinit() {
	C.avformat_network_deinit()
}

pub struct AudioStreamInfo {
pub:
	stream_index int
	codec_id     libavcodec.AVCodecID
	sample_rate  int
	channels     int
	bit_rate     i64
	time_base    C.AVRational
	duration_ms  i64
}

pub struct CustomIO {
pub mut:
	ptr &C.AVIOContext = unsafe { nil }
}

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
	avio := C.avio_alloc_context(buf,
		i32(buffer_size),
		write_flag,
		opaque,
		read_fn,
		write_fn,
		seek_fn)
	if avio == unsafe { nil } {
		C.av_free(buf)
		return error('avio_alloc_context failed')
	}
	return CustomIO{
		ptr: avio
	}
}

pub fn (mut io CustomIO) free() {
	if io.ptr != unsafe { nil } {
		C.avio_context_free(&io.ptr)
		io.ptr = unsafe { nil }
	}
}

pub struct FormatContext {
pub mut:
	ptr       &C.AVFormatContext = unsafe { nil }
	is_output bool
}

pub fn open_input(url string) !FormatContext {
	mut ctx := &C.AVFormatContext(unsafe { nil })
	open_res := C.avformat_open_input(&ctx, &char(url.str), unsafe { nil }, unsafe { nil })
	libavutil.check_err(open_res, 'avformat_open_input')!

	info_res := C.avformat_find_stream_info(ctx, unsafe { nil })
	libavutil.check_err(info_res, 'avformat_find_stream_info') or {
		C.avformat_close_input(&ctx)
		return err
	}

	return FormatContext{
		ptr: ctx
	}
}

pub fn open_custom_input(io &CustomIO) !FormatContext {
	mut ctx := C.avformat_alloc_context()
	if ctx == unsafe { nil } {
		return error('avformat_alloc_context failed')
	}
	C.vff_fmt_set_pb(ctx, io.ptr, 1)

	open_res := C.avformat_open_input(&ctx, unsafe { nil }, unsafe { nil }, unsafe { nil })
	libavutil.check_err(open_res, 'avformat_open_input (custom io)')!

	info_res := C.avformat_find_stream_info(ctx, unsafe { nil })
	libavutil.check_err(info_res, 'avformat_find_stream_info (custom io)') or {
		C.avformat_close_input(&ctx)
		return err
	}

	return FormatContext{
		ptr: ctx
	}
}

pub fn (f &FormatContext) nb_streams() int {
	return int(C.vff_fmt_nb_streams(f.ptr))
}

pub fn (f &FormatContext) duration_ms() i64 {
	dur := C.vff_fmt_duration(f.ptr)
	if dur <= 0 || dur == libavutil.av_nopts_value {
		return 0
	}
	return dur / 1000
}

pub fn (f &FormatContext) find_best_audio_stream() !AudioStreamInfo {
	mut dec := &C.AVCodec(unsafe { nil })
	idx := C.av_find_best_stream(f.ptr, .audio, -1, -1, &dec, 0)
	libavutil.check_err(idx, 'av_find_best_stream')!

	st := C.vff_fmt_stream(f.ptr, idx)
	if st == unsafe { nil } {
		return error('stream ${idx} is null')
	}
	par := C.vff_stream_codecpar(st)
	if par == unsafe { nil } {
		return error('stream ${idx} codecpar is null')
	}

	tb := C.vff_stream_time_base(st)
	st_dur := C.vff_stream_duration(st)
	mut dur_ms := f.duration_ms()
	if st_dur > 0 && st_dur != libavutil.av_nopts_value && tb.den > 0 {
		dur_ms = libavutil.rescale_q(st_dur, tb, libavutil.rational(1, 1000))
	}

	return AudioStreamInfo{
		stream_index: int(idx)
		codec_id:     C.vff_codecpar_codec_id(par)
		sample_rate:  int(C.vff_codecpar_sample_rate(par))
		channels:     int(C.vff_codecpar_channels(par))
		bit_rate:     C.vff_codecpar_bit_rate(par)
		time_base:    tb
		duration_ms:  dur_ms
	}
}

pub fn (f &FormatContext) stream_codecpar(stream_index int) ?&C.AVCodecParameters {
	st := C.vff_fmt_stream(f.ptr, i32(stream_index))
	if st == unsafe { nil } {
		return none
	}
	par := C.vff_stream_codecpar(st)
	if par == unsafe { nil } {
		return none
	}
	return par
}

// read_packet reads the next packet; returns false on EOF.
pub fn (mut f FormatContext) read_packet(mut pkt libavcodec.Packet) !bool {
	pkt.unref()
	res := C.av_read_frame(f.ptr, pkt.ptr)
	if res == 0 {
		return true
	}
	if res == libavcodec.averror_eof {
		return false
	}
	libavutil.check_err(res, 'av_read_frame')!
	return false
}

// seek_ms seeks the given audio stream to `position_ms`.
pub fn (mut f FormatContext) seek_ms(stream_index int, position_ms i64) ! {
	st := C.vff_fmt_stream(f.ptr, i32(stream_index))
	if st == unsafe { nil } {
		return error('invalid stream index ${stream_index}')
	}
	tb := C.vff_stream_time_base(st)
	target_ts := libavutil.rescale_q(position_ms, libavutil.rational(1, 1000), tb)
	res := C.av_seek_frame(f.ptr, i32(stream_index), target_ts, avseek_flag_backward)
	libavutil.check_err(res, 'av_seek_frame')!
	C.avformat_flush(f.ptr)
}

pub fn (mut f FormatContext) close() {
	if f.ptr != unsafe { nil } {
		if f.is_output {
			C.avformat_free_context(f.ptr)
		} else {
			C.avformat_close_input(&f.ptr)
		}
		f.ptr = unsafe { nil }
	}
}
