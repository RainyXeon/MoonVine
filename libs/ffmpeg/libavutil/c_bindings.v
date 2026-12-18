module libavutil

#flag -I@DIR/../c/include

$if linux {
	$if amd64 {
		#flag -L@DIR/../c/lib/linux_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/linux_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/linux_arm64
	}
	#flag -lavutil -lcrypto -lz -lm -lpthread -ldl
} $else $if windows {
	$if amd64 {
		#flag -L@DIR/../c/lib/windows_x86_64
	} $else $if i386 {
		#flag -L@DIR/../c/lib/windows_x86
	} $else $if arm64 {
		#flag -L@DIR/../c/lib/windows_arm64
	}
	#flag -lavutil -lcrypto -lz -lws2_32 -lcrypt32 -lbcrypt
}

#include <libavutil/audio_fifo.h>
#include <libavutil/avutil.h>
#include <libavutil/channel_layout.h>
#include <libavutil/error.h>
#include <libavutil/frame.h>
#include <libavutil/log.h>
#include <libavutil/mathematics.h>
#include <libavutil/mem.h>
#include <libavutil/opt.h>
#include <libavutil/rational.h>
#include <libavutil/samplefmt.h>
#include <vhelpers/libavutil.h>

pub const av_nopts_value = i64(-9223372036854775808) // INT64_MIN
pub const av_time_base = i32(1000000)

// Log levels
pub const av_log_quiet = i32(-8)
pub const av_log_panic = i32(0)
pub const av_log_fatal = i32(8)
pub const av_log_error = i32(16)
pub const av_log_warning = i32(24)
pub const av_log_info = i32(32)
pub const av_log_verbose = i32(40)
pub const av_log_debug = i32(48)
pub const av_log_trace = i32(56)

// AVOption search flags
pub const av_opt_search_children = i32(1 << 0)
pub const av_opt_search_fake_obj = i32(1 << 1)
pub const av_opt_allow_null = i32(1 << 2)
pub const av_opt_multi_component_range = i32(1 << 12)

// Common channel masks
pub const av_ch_layout_mono = u64(0x00000004)
pub const av_ch_layout_stereo = u64(0x00000003)
pub const av_ch_layout_2point1 = u64(0x0000000b)
pub const av_ch_layout_surround = u64(0x00000007)
pub const av_ch_layout_5point1 = u64(0x0000003f)
pub const av_ch_layout_7point1 = u64(0x0000063f)

pub enum AVMediaType as i32 {
	unknown    = -1
	video      = 0
	audio      = 1
	data       = 2
	subtitle   = 3
	attachment = 4
	nb         = 5
}

pub enum AVSampleFormat as i32 {
	none = -1
	u8   = 0
	s16  = 1
	s32  = 2
	flt  = 3
	dbl  = 4
	u8p  = 5
	s16p = 6
	s32p = 7
	fltp = 8
	dblp = 9
	s64  = 10
	s64p = 11
	nb   = 12
}

pub enum AVChannelOrder as i32 {
	unspec      = 0
	native      = 1
	custom      = 2
	ambisonic   = 3
	ff_binaural = 4
}

pub enum AVRounding as i32 {
	zero        = 0
	inf         = 1
	down        = 2
	up          = 3
	near_inf    = 5
	pass_minmax = 8192
}

@[typedef]
pub struct C.AVRational {
pub mut:
	num i32
	den i32
}

@[typedef]
pub struct C.AVAudioFifo {}

@[typedef]
pub struct C.AVBufferRef {
pub mut:
	buffer voidptr
	data   &u8
	size   uint
}

@[typedef]
pub struct C.AVChannelLayout {
pub mut:
	order       AVChannelOrder
	nb_channels i32
	u           u64
	opaque      voidptr
}

@[typedef]
pub struct C.AVFrame {}

// Version, configuration & logging
fn C.avutil_version() u32
fn C.av_version_info() &char
fn C.avutil_configuration() &char
fn C.avutil_license() &char
fn C.av_log_set_level(level i32)
fn C.av_log_get_level() i32
fn C.av_strerror(errnum i32, errbuf &char, errbuf_size uint) i32
fn C.av_get_media_type_string(media_type AVMediaType) &char

// Memory management
fn C.av_malloc(size uint) voidptr
fn C.av_mallocz(size uint) voidptr
fn C.av_realloc(ptr voidptr, size uint) voidptr
fn C.av_free(ptr voidptr)
fn C.av_freep(ptr voidptr)
fn C.av_strdup(s &char) &char

// Rational & timestamp math
fn C.av_rescale(a i64, b i64, c i64) i64
fn C.av_rescale_rnd(a i64, b i64, c i64, rnd AVRounding) i64
fn C.av_rescale_q(a i64, bq C.AVRational, cq C.AVRational) i64
fn C.av_rescale_q_rnd(a i64, bq C.AVRational, cq C.AVRational, rnd AVRounding) i64
fn C.av_compare_ts(ts_a i64, tb_a C.AVRational, ts_b i64, tb_b C.AVRational) i32
fn C.av_add_q(b C.AVRational, c C.AVRational) C.AVRational
fn C.av_mul_q(b C.AVRational, c C.AVRational) C.AVRational
fn C.av_div_q(b C.AVRational, c C.AVRational) C.AVRational
fn C.av_d2q(d f64, max i32) C.AVRational

// AVOptions
fn C.av_opt_set(obj voidptr, name &char, val &char, search_flags i32) i32
fn C.av_opt_set_int(obj voidptr, name &char, val i64, search_flags i32) i32
fn C.av_opt_set_double(obj voidptr, name &char, val f64, search_flags i32) i32
fn C.av_opt_set_q(obj voidptr, name &char, val C.AVRational, search_flags i32) i32
fn C.av_opt_set_sample_fmt(obj voidptr, name &char, fmt AVSampleFormat, search_flags i32) i32
fn C.av_opt_set_chlayout(obj voidptr, name &char, layout &C.AVChannelLayout, search_flags i32) i32
fn C.av_opt_get_int(obj voidptr, name &char, search_flags i32, out_val &i64) i32

// Sample formats & audio buffers
fn C.av_get_sample_fmt_name(sample_fmt AVSampleFormat) &char
fn C.av_get_sample_fmt(name &char) AVSampleFormat
fn C.av_get_packed_sample_fmt(sample_fmt AVSampleFormat) AVSampleFormat
fn C.av_get_planar_sample_fmt(sample_fmt AVSampleFormat) AVSampleFormat
fn C.av_get_bytes_per_sample(sample_fmt AVSampleFormat) i32
fn C.av_sample_fmt_is_planar(sample_fmt AVSampleFormat) i32
fn C.av_samples_get_buffer_size(linesize &i32, nb_channels i32, nb_samples i32, sample_fmt AVSampleFormat, align i32) i32
fn C.av_samples_alloc(audio_data &&u8, linesize &i32, nb_channels i32, nb_samples i32, sample_fmt AVSampleFormat, align i32) i32
fn C.av_samples_set_silence(audio_data &&u8, offset i32, nb_samples i32, nb_channels i32, sample_fmt AVSampleFormat) i32

// Channel layouts
fn C.av_channel_layout_default(ch_layout &C.AVChannelLayout, nb_channels i32)
fn C.av_channel_layout_from_mask(channel_layout &C.AVChannelLayout, mask u64) i32
fn C.av_channel_layout_from_string(channel_layout &C.AVChannelLayout, str &char) i32
fn C.av_channel_layout_describe(channel_layout &C.AVChannelLayout, buf &char, buf_size uint) i32
fn C.av_channel_layout_copy(dst &C.AVChannelLayout, src &C.AVChannelLayout) i32
fn C.av_channel_layout_compare(chl &C.AVChannelLayout, chl1 &C.AVChannelLayout) i32
fn C.av_channel_layout_check(channel_layout &C.AVChannelLayout) i32
fn C.av_channel_layout_uninit(channel_layout &C.AVChannelLayout)

// AVFrame lifecycle
fn C.av_frame_alloc() &C.AVFrame
fn C.av_frame_free(frame &&C.AVFrame)
fn C.av_frame_ref(dst &C.AVFrame, src &C.AVFrame) i32
fn C.av_frame_clone(src &C.AVFrame) &C.AVFrame
fn C.av_frame_unref(frame &C.AVFrame)
fn C.av_frame_move_ref(dst &C.AVFrame, src &C.AVFrame)
fn C.av_frame_get_buffer(frame &C.AVFrame, align i32) i32
fn C.av_frame_is_writable(frame &C.AVFrame) i32
fn C.av_frame_make_writable(frame &C.AVFrame) i32
fn C.av_frame_copy(dst &C.AVFrame, src &C.AVFrame) i32
fn C.av_frame_copy_props(dst &C.AVFrame, src &C.AVFrame) i32

// AVAudioFifo
fn C.av_audio_fifo_alloc(sample_fmt AVSampleFormat, channels i32, nb_samples i32) &C.AVAudioFifo
fn C.av_audio_fifo_free(af &C.AVAudioFifo)
fn C.av_audio_fifo_realloc(af &C.AVAudioFifo, nb_samples i32) i32
fn C.av_audio_fifo_write(af &C.AVAudioFifo, data &voidptr, nb_samples i32) i32
fn C.av_audio_fifo_peek(af &C.AVAudioFifo, data &voidptr, nb_samples i32) i32
fn C.av_audio_fifo_read(af &C.AVAudioFifo, data &voidptr, nb_samples i32) i32
fn C.av_audio_fifo_drain(af &C.AVAudioFifo, nb_samples i32) i32
fn C.av_audio_fifo_reset(af &C.AVAudioFifo)
fn C.av_audio_fifo_size(af &C.AVAudioFifo) i32
fn C.av_audio_fifo_space(af &C.AVAudioFifo) i32

// Helpers
fn C.vff_frame_setup_audio(frame &C.AVFrame, nb_samples i32, sample_rate i32, format AVSampleFormat, nb_channels i32)
fn C.vff_frame_data(frame &C.AVFrame, plane i32) &u8
fn C.vff_frame_linesize(frame &C.AVFrame, plane i32) i32
fn C.vff_frame_nb_samples(frame &C.AVFrame) i32
fn C.vff_frame_sample_rate(frame &C.AVFrame) i32
fn C.vff_frame_channels(frame &C.AVFrame) i32
fn C.vff_frame_pts(frame &C.AVFrame) i64
fn C.vff_frame_set_pts(frame &C.AVFrame, pts i64)
