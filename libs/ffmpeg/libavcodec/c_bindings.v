module libavcodec

import libs.ffmpeg.libavutil

#flag -I@DIR/../c/include

$if linux {
	$if amd64 {
		#flag -L@DIR/../c/lib/linux_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/linux_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/linux_arm64
	}
	#flag -Wl,--no-relax
	#flag -lavcodec -lswresample -lavutil -lopus -lcrypto -lz -lm -lpthread -ldl
} $else $if windows {
	$if amd64 {
		#flag -L@DIR/../c/lib/windows_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/windows_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/windows_arm64
	}
	#flag -lavcodec -lswresample -lavutil -lopus -lcrypto -lz -lws2_32 -lcrypt32 -lbcrypt
}

#include <libavcodec/avcodec.h>
#include <libavcodec/codec.h>
#include <libavcodec/codec_id.h>
#include <libavcodec/codec_par.h>
#include <libavcodec/packet.h>
#include <vhelpers/libavcodec.h>

pub const averror_eof = i32(-541478725) // MKTAG('E','O','F',' ')
pub const averror_eagain = i32(-11)
pub const av_pkt_flag_key = i32(0x0001)
pub const av_pkt_flag_corrupt = i32(0x0002)

pub enum AVCodecID as i32 {
	none      = 0
	pcm_s16le = 0x10000
	pcm_s16be = 0x10001
	pcm_u16le = 0x10002
	pcm_u16be = 0x10003
	pcm_s8    = 0x10004
	pcm_u8    = 0x10005
	pcm_mulaw = 0x10006
	pcm_alaw  = 0x10007
	pcm_s32le = 0x10008
	pcm_s32be = 0x10009
	pcm_f32be = 0x10016
	pcm_f32le = 0x10017
	pcm_f64be = 0x10018
	pcm_f64le = 0x10019
	mp2       = 0x15000
	mp3       = 0x15001
	aac       = 0x15002
	ac3       = 0x15003
	dts       = 0x15004
	vorbis    = 0x15005
	flac      = 0x1500c
	alac      = 0x15010
	eac3      = 0x15028
	aac_latm  = 0x15031
	opus      = 0x1503c
}

@[typedef]
pub struct C.AVCodec {}

@[typedef]
pub struct C.AVCodecParameters {}

@[typedef]
pub struct C.AVPacket {}

@[typedef]
pub struct C.AVCodecContext {}

@[typedef]
pub struct C.AVCodecParserContext {}

// Version & metadata
fn C.avcodec_version() u32
fn C.avcodec_configuration() &char
fn C.avcodec_license() &char
fn C.avcodec_get_name(id AVCodecID) &char

// Codec discovery
fn C.avcodec_find_decoder(id AVCodecID) &C.AVCodec
fn C.avcodec_find_decoder_by_name(name &char) &C.AVCodec
fn C.avcodec_find_encoder(id AVCodecID) &C.AVCodec
fn C.avcodec_find_encoder_by_name(name &char) &C.AVCodec
fn C.av_codec_is_encoder(codec &C.AVCodec) i32
fn C.av_codec_is_decoder(codec &C.AVCodec) i32

// Codec context & parameters
fn C.avcodec_alloc_context3(codec &C.AVCodec) &C.AVCodecContext
fn C.avcodec_free_context(avctx &&C.AVCodecContext)
fn C.avcodec_parameters_alloc() &C.AVCodecParameters
fn C.avcodec_parameters_free(par &&C.AVCodecParameters)
fn C.avcodec_parameters_copy(dst &C.AVCodecParameters, src &C.AVCodecParameters) i32
fn C.avcodec_parameters_to_context(codec &C.AVCodecContext, par &C.AVCodecParameters) i32
fn C.avcodec_parameters_from_context(par &C.AVCodecParameters, codec &C.AVCodecContext) i32
fn C.avcodec_open2(avctx &C.AVCodecContext, codec &C.AVCodec, options voidptr) i32
fn C.avcodec_is_open(s &C.AVCodecContext) i32
fn C.avcodec_flush_buffers(avctx &C.AVCodecContext)

// Send/receive decode & encode pipeline
fn C.avcodec_send_packet(avctx &C.AVCodecContext, avpkt &C.AVPacket) i32
fn C.avcodec_receive_frame(avctx &C.AVCodecContext, frame &C.AVFrame) i32
fn C.avcodec_send_frame(avctx &C.AVCodecContext, frame &C.AVFrame) i32
fn C.avcodec_receive_packet(avctx &C.AVCodecContext, avpkt &C.AVPacket) i32

// Packet lifecycle
fn C.av_packet_alloc() &C.AVPacket
fn C.av_packet_free(pkt &&C.AVPacket)
fn C.av_new_packet(pkt &C.AVPacket, size i32) i32
fn C.av_packet_unref(pkt &C.AVPacket)
fn C.av_packet_ref(dst &C.AVPacket, src &C.AVPacket) i32
fn C.av_packet_clone(src &C.AVPacket) &C.AVPacket
fn C.av_packet_rescale_ts(pkt &C.AVPacket, tb_src C.AVRational, tb_dst C.AVRational)

// Raw bitstream parser (for framing raw ADTS/MP3/Opus streams without a container)
fn C.av_parser_init(codec_id i32) &C.AVCodecParserContext
fn C.av_parser_parse2(s &C.AVCodecParserContext, avctx &C.AVCodecContext, poutbuf &&u8, poutbuf_size &i32, buf &u8, buf_size i32, pts i64, dts i64, pos i64) i32
fn C.av_parser_close(s &C.AVCodecParserContext)

// Helpers
fn C.vff_codec_name(codec &C.AVCodec) &char
fn C.vff_codec_id(codec &C.AVCodec) AVCodecID
fn C.vff_codec_ctx_sample_rate(ctx &C.AVCodecContext) i32
fn C.vff_codec_ctx_channels(ctx &C.AVCodecContext) i32
fn C.vff_codec_ctx_sample_fmt(ctx &C.AVCodecContext) libavutil.AVSampleFormat
fn C.vff_codec_ctx_frame_size(ctx &C.AVCodecContext) i32
fn C.vff_codec_ctx_setup_audio_encoder(ctx &C.AVCodecContext, sample_fmt libavutil.AVSampleFormat, sample_rate i32, nb_channels i32, bit_rate i64) i32
fn C.vff_codec_ctx_setup_audio_decoder(ctx &C.AVCodecContext, sample_fmt libavutil.AVSampleFormat, sample_rate i32, nb_channels i32) i32
fn C.vff_codec_ctx_copy_extradata(dst &C.AVCodecContext, src &C.AVCodecContext) i32
fn C.vff_packet_data(pkt &C.AVPacket) &u8
fn C.vff_packet_size(pkt &C.AVPacket) i32
fn C.vff_packet_pts(pkt &C.AVPacket) i64
fn C.vff_packet_set_pts(pkt &C.AVPacket, pts i64)
fn C.vff_packet_dts(pkt &C.AVPacket) i64
fn C.vff_packet_set_dts(pkt &C.AVPacket, dts i64)
fn C.vff_packet_duration(pkt &C.AVPacket) i64
fn C.vff_packet_set_duration(pkt &C.AVPacket, duration i64)
fn C.vff_packet_stream_index(pkt &C.AVPacket) i32
fn C.vff_packet_set_stream_index(pkt &C.AVPacket, idx i32)
