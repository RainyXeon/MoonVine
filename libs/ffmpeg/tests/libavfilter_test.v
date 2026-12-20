module tests

import libs.ffmpeg.libavutil
import libs.ffmpeg.libavfilter

fn test_libavfilter_version_and_core_filters() {
	libavutil.silence_logs()
	assert libavfilter.version() > 0

	for name in ['abuffer', 'abuffersink', 'anull', 'volume', 'equalizer', 'atempo', 'aresample'] {
		assert libavfilter.has_filter(name), 'missing filter: ${name}'
	}
}

fn test_audio_filter_volume_and_format_conversion() {
	libavutil.silence_logs()

	mut fg := libavfilter.new_audio_filter_graph(
		in_sample_rate:  44100
		in_sample_fmt:   .fltp
		in_channels:     1
		out_sample_rate: 48000
		out_sample_fmt:  .s16
		out_channels:    2
		filter_descr:    'volume=0.5'
	) or {
		assert false, 'new_audio_filter_graph failed: ${err}'
		return
	}
	defer {
		fg.free()
	}
	fg.set_output_frame_size(960)

	mut in_frame := libavutil.new_audio_frame(1024, 44100, .fltp, 1) or {
		assert false, 'new_audio_frame failed: ${err}'
		return
	}
	defer {
		in_frame.free()
	}
	in_frame.make_writable() or {
		assert false, 'make_writable failed: ${err}'
		return
	}

	// Feed constant 0.8 float -> after volume=0.5 -> ~0.4 -> s16 ~13107 (or ~9268 if -3dB pan)
	unsafe {
		samples := &f32(in_frame.data(0))
		for i in 0 .. 1024 {
			samples[i] = 0.8
		}
	}

	fg.push_frame(&in_frame) or {
		assert false, 'push_frame failed: ${err}'
		return
	}
	fg.flush() or {
		assert false, 'flush failed: ${err}'
		return
	}

	mut out_frame := libavutil.new_frame() or {
		assert false, 'new_frame failed: ${err}'
		return
	}
	defer {
		out_frame.free()
	}

	got := fg.pull_frame(mut out_frame) or {
		assert false, 'pull_frame failed: ${err}'
		return
	}
	assert got
	assert out_frame.nb_samples() == 960
	assert out_frame.sample_rate() == 48000
	assert out_frame.channels() == 2

	unsafe {
		out_samples := &i16(out_frame.data(0))
		mid := out_samples[480 * 2]
		assert mid > 7500 && mid < 14500
	}
}
