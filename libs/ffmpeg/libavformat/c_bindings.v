module libavformat

import libs.ffmpeg.libavutil
import libs.ffmpeg.libavcodec

#flag -I@DIR/../c/include

$if linux {
	$if amd64 {
		#flag -L@DIR/../c/lib/linux_x86_64
		#flag -Wl,--no-relax
	} $else $if i386 {
		#flag -L@DIR/../c/lib/linux_x86
		#flag -Wl,--no-relax
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/linux_arm64
	}
	#flag -lavformat -lavcodec -lswresample -lavutil -lopus -lssl -lcrypto -lz -lm -lpthread -ldl
} $else $if windows {
	$if amd64 {
		#flag -L@DIR/../c/lib/windows_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/windows_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/windows_arm64
	}
	#flag -lavformat -lavcodec -lswresample -lavutil -lopus -lssl -lcrypto -lz -lws2_32 -lcrypt32 -lbcrypt
}

#include <libavformat/avformat.h>
#include <libavformat/avio.h>
#include <vhelpers/libavformat.h>

pub const avseek_flag_backward = i32(1)
pub const avseek_flag_byte = i32(2)
pub const avseek_flag_any = i32(4)
pub const avseek_flag_frame = i32(8)
pub const avseek_size = i32(0x10000)

pub const avio_flag_read = i32(1)
pub const avio_flag_write = i32(2)
pub const avio_flag_read_write = i32(3)

pub type AvioReadPacketFn = fn (opaque voidptr, buf &u8, buf_size i32) i32
pub type AvioWritePacketFn = fn (opaque voidptr, buf &u8, buf_size i32) i32
pub type AvioSeekFn = fn (opaque voidptr, offset i64, whence i32) i64

@[typedef]
pub struct C.AVFormatContext {}

@[typedef]
pub struct C.AVStream {}

@[typedef]
pub struct C.AVInputFormat {}

@[typedef]
pub struct C.AVOutputFormat {}

@[typedef]
pub struct C.AVIOContext {}

// Version & network init
fn C.avformat_version() u32
fn C.avformat_configuration() &char
fn C.avformat_license() &char
fn C.avformat_network_init() i32
fn C.avformat_network_deinit() i32

// Context & demuxing lifecycle
fn C.avformat_alloc_context() &C.AVFormatContext
fn C.avformat_free_context(s &C.AVFormatContext)
fn C.avformat_open_input(ps &&C.AVFormatContext, url &char, fmt &C.AVInputFormat, options voidptr) i32
fn C.avformat_close_input(s &&C.AVFormatContext)
fn C.avformat_find_stream_info(ic &C.AVFormatContext, options voidptr) i32
fn C.av_find_best_stream(ic &C.AVFormatContext, @type libavutil.AVMediaType, wanted_stream_nb i32, related_stream i32, decoder_ret &&C.AVCodec, flags i32) i32
fn C.av_read_frame(s &C.AVFormatContext, pkt &C.AVPacket) i32
fn C.av_seek_frame(s &C.AVFormatContext, stream_index i32, timestamp i64, flags i32) i32
fn C.avformat_seek_file(s &C.AVFormatContext, stream_index i32, min_ts i64, ts i64, max_ts i64, flags i32) i32
fn C.avformat_flush(s &C.AVFormatContext) i32
fn C.av_read_play(s &C.AVFormatContext) i32
fn C.av_read_pause(s &C.AVFormatContext) i32

// Muxing (e.g., Ogg/WebM muxing for tests or file export)
fn C.avformat_alloc_output_context2(ctx &&C.AVFormatContext, oformat &C.AVOutputFormat, format_name &char, filename &char) i32
fn C.avformat_new_stream(s &C.AVFormatContext, c &C.AVCodec) &C.AVStream
fn C.avformat_write_header(s &C.AVFormatContext, options voidptr) i32
fn C.av_interleaved_write_frame(s &C.AVFormatContext, pkt &C.AVPacket) i32
fn C.av_write_trailer(s &C.AVFormatContext) i32

// Custom AVIOContext (in-memory / HTTP range / custom stream callbacks)
fn C.avio_alloc_context(buffer &u8, buffer_size i32, write_flag i32, opaque voidptr, read_packet AvioReadPacketFn, write_packet AvioWritePacketFn, seek AvioSeekFn) &C.AVIOContext
fn C.avio_context_free(s &&C.AVIOContext)
fn C.avio_open(s &&C.AVIOContext, url &char, flags i32) i32
fn C.avio_closep(s &&C.AVIOContext) i32
fn C.avio_open_dyn_buf(s &&C.AVIOContext) i32
fn C.avio_close_dyn_buf(s &C.AVIOContext, pbuffer &&u8) i32

// Helpers
fn C.vff_fmt_nb_streams(ic &C.AVFormatContext) u32
fn C.vff_fmt_duration(ic &C.AVFormatContext) i64
fn C.vff_fmt_bit_rate(ic &C.AVFormatContext) i64
fn C.vff_fmt_stream(ic &C.AVFormatContext, index i32) &C.AVStream
fn C.vff_stream_codecpar(st &C.AVStream) &C.AVCodecParameters
fn C.vff_stream_time_base(st &C.AVStream) C.AVRational
fn C.vff_stream_duration(st &C.AVStream) i64
fn C.vff_stream_start_time(st &C.AVStream) i64
fn C.vff_codecpar_codec_type(par &C.AVCodecParameters) libavutil.AVMediaType
fn C.vff_codecpar_codec_id(par &C.AVCodecParameters) libavcodec.AVCodecID
fn C.vff_codecpar_sample_rate(par &C.AVCodecParameters) i32
fn C.vff_codecpar_channels(par &C.AVCodecParameters) i32
fn C.vff_codecpar_format(par &C.AVCodecParameters) i32
fn C.vff_codecpar_bit_rate(par &C.AVCodecParameters) i64
fn C.vff_fmt_set_pb(ic &C.AVFormatContext, pb &C.AVIOContext, custom_io i32)
