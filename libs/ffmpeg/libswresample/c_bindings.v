module libswresample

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
	#flag -lswresample -lavutil -lcrypto -lz -lm -lpthread -ldl
} $else $if windows {
	$if amd64 {
		#flag -L@DIR/../c/lib/windows_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/windows_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/windows_arm64
	}
	#flag -lswresample -lavutil -lcrypto -lz -lws2_32 -lcrypt32 -lbcrypt
}

#include <libswresample/swresample.h>
#include <vhelpers/libswresample.h>

@[typedef]
pub struct C.SwrContext {}

// Version & configuration
fn C.swresample_version() u32
fn C.swresample_configuration() &char
fn C.swresample_license() &char

// Lifecycle & configuration
fn C.swr_alloc() &C.SwrContext
fn C.swr_init(s &C.SwrContext) i32
fn C.swr_is_initialized(s &C.SwrContext) i32
fn C.swr_free(s &&C.SwrContext)
fn C.swr_close(s &C.SwrContext)

// Conversion & delay/buffering
fn C.swr_convert(s &C.SwrContext, out &&u8, out_count i32, @in &&u8, in_count i32) i32
fn C.swr_convert_frame(swr &C.SwrContext, output &C.AVFrame, input &C.AVFrame) i32
fn C.swr_config_frame(swr &C.SwrContext, out &C.AVFrame, @in &C.AVFrame) i32
fn C.swr_next_pts(s &C.SwrContext, pts i64) i64
fn C.swr_set_compensation(s &C.SwrContext, sample_delta i32, compensation_distance i32) i32
fn C.swr_drop_output(s &C.SwrContext, count i32) i32
fn C.swr_inject_silence(s &C.SwrContext, count i32) i32
fn C.swr_get_delay(s &C.SwrContext, base i64) i64
fn C.swr_get_out_samples(s &C.SwrContext, in_samples i32) i32

// Helpers
fn C.vff_swr_alloc_set_opts(pswr &&C.SwrContext, out_channels i32, out_sample_fmt libavutil.AVSampleFormat, out_sample_rate i32, in_channels i32, in_sample_fmt libavutil.AVSampleFormat, in_sample_rate i32) i32
fn C.vff_swr_convert_frame_buffers(swr &C.SwrContext, out_frame &C.AVFrame, in_frame &C.AVFrame) i32
