module libavfilter

import libs.ffmpeg.libavutil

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
	#flag -lavfilter -lavformat -lavcodec -lswresample -lavutil -lopus -lssl -lcrypto -lz -lm -lpthread -ldl
} $else $if windows {
	$if amd64 {
		#flag -L@DIR/../c/lib/windows_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/windows_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/windows_arm64
	}
	#flag -lavfilter -lavformat -lavcodec -lswresample -lavutil -lopus -lssl -lcrypto -lz -lws2_32 -lcrypt32 -lbcrypt
}

#include <libavfilter/avfilter.h>
#include <libavfilter/buffersink.h>
#include <libavfilter/buffersrc.h>
#include <vhelpers/libavfilter.h>

pub const av_buffersrc_flag_no_check_format = i32(1)
pub const av_buffersrc_flag_push = i32(4)
pub const av_buffersrc_flag_keep_ref = i32(8)

pub const averror_eof = i32(-541478725)
pub const averror_eagain = i32(-11)

@[typedef]
pub struct C.AVFilterGraph {}

@[typedef]
pub struct C.AVFilterContext {}

@[typedef]
pub struct C.AVFilter {}

// Version & metadata
fn C.avfilter_version() u32
fn C.avfilter_configuration() &char
fn C.avfilter_license() &char
fn C.avfilter_get_by_name(name &char) &C.AVFilter

// Graph lifecycle
fn C.avfilter_graph_alloc() &C.AVFilterGraph
fn C.avfilter_graph_free(graph &&C.AVFilterGraph)
fn C.avfilter_graph_config(graphctx &C.AVFilterGraph, log_ctx voidptr) i32
fn C.avfilter_graph_dump(graph &C.AVFilterGraph, options &char) &char

// Buffersrc & buffersink I/O
fn C.av_buffersrc_add_frame_flags(buffer_src &C.AVFilterContext, frame &C.AVFrame, flags i32) i32
fn C.av_buffersink_get_frame(ctx &C.AVFilterContext, frame &C.AVFrame) i32
fn C.av_buffersink_get_samples(ctx &C.AVFilterContext, frame &C.AVFrame, nb_samples i32) i32
fn C.av_buffersink_set_frame_size(ctx &C.AVFilterContext, frame_size u32)

// Helpers
fn C.vff_filter_build_audio_graph(out_graph &&C.AVFilterGraph, out_src &&C.AVFilterContext, out_sink &&C.AVFilterContext, in_sample_rate i32, in_sample_fmt libavutil.AVSampleFormat, in_channels i32, out_sample_rate i32, out_sample_fmt libavutil.AVSampleFormat, out_channels i32, filter_descr &char) i32
fn C.vff_filter_send_command(graph &C.AVFilterGraph, target &char, cmd &char, arg &char) i32
