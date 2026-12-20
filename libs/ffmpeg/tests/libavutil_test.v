module tests

import libs.ffmpeg.libavutil

fn test_version_and_logging() {
	assert libavutil.version() > 0
	assert libavutil.version_info().len > 0

	prev := libavutil.get_log_level()
	libavutil.silence_logs()
	assert libavutil.get_log_level() == libavutil.av_log_quiet
	libavutil.set_log_level(prev)
	assert libavutil.get_log_level() == prev
}

fn test_error_strings() {
	msg := libavutil.strerror(-22) // EINVAL
	assert msg.len > 0
}

fn test_rational_math() {
	tb_44k := libavutil.rational(1, 44100)
	tb_48k := libavutil.rational(1, 48000)
	assert libavutil.rescale_q(44100, tb_44k, tb_48k) == 48000
}

fn test_sample_formats() {
	assert libavutil.sample_fmt_name(.s16) == 's16'
	assert libavutil.sample_fmt_name(.fltp) == 'fltp'
	assert libavutil.parse_sample_fmt('s16') == .s16
	assert libavutil.bytes_per_sample(.s16) == 2
	assert libavutil.bytes_per_sample(.flt) == 4
	assert !libavutil.sample_fmt_is_planar(.s16)
	assert libavutil.sample_fmt_is_planar(.fltp)

	buf_size := libavutil.samples_buffer_size(2, 960, .s16, 1) or {
		assert false, 'samples_buffer_size failed: ${err}'
		return
	}
	assert buf_size == 3840
}

fn test_channel_layouts() {
	mut stereo := libavutil.channel_layout_default(2)
	defer {
		stereo.uninit()
	}
	assert stereo.is_valid()
	assert stereo.raw.nb_channels == 2
	assert stereo.describe() == 'stereo'

	mut from_str := libavutil.channel_layout_from_string('stereo') or {
		assert false, 'channel_layout_from_string failed: ${err}'
		return
	}
	defer {
		from_str.uninit()
	}
	assert stereo.equals(&from_str)
}

fn test_audio_frame_and_fifo() {
	mut in_frame := libavutil.new_audio_frame(1024, 48000, .s16, 2) or {
		assert false, 'new_audio_frame failed: ${err}'
		return
	}
	defer {
		in_frame.free()
	}
	assert in_frame.nb_samples() == 1024
	assert in_frame.sample_rate() == 48000
	assert in_frame.channels() == 2

	in_frame.make_writable() or {
		assert false, 'make_writable failed: ${err}'
		return
	}

	unsafe {
		samples := &i16(in_frame.data(0))
		for i in 0 .. 1024 * 2 {
			samples[i] = i16(i)
		}
	}

	mut fifo := libavutil.new_audio_fifo(.s16, 2, 1024) or {
		assert false, 'new_audio_fifo failed: ${err}'
		return
	}
	defer {
		fifo.free()
	}

	in_ptrs := [voidptr(in_frame.data(0))]
	written := fifo.write(&in_ptrs[0], 1024) or {
		assert false, 'fifo.write failed: ${err}'
		return
	}
	assert written == 1024
	assert fifo.size() == 1024

	mut out_frame := libavutil.new_audio_frame(960, 48000, .s16, 2) or {
		assert false, 'new_audio_frame failed: ${err}'
		return
	}
	defer {
		out_frame.free()
	}

	out_ptrs := [voidptr(out_frame.data(0))]
	read_count := fifo.read(&out_ptrs[0], 960) or {
		assert false, 'fifo.read failed: ${err}'
		return
	}
	assert read_count == 960
	assert fifo.size() == 64

	unsafe {
		out_samples := &i16(out_frame.data(0))
		assert out_samples[0] == 0
		assert out_samples[1] == 1
		assert out_samples[959 * 2] == i16(959 * 2)
	}
}
