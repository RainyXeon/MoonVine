module tests

import libs.ffmpeg.libavutil
import libs.ffmpeg.libswresample

fn test_swresample_version() {
	libavutil.silence_logs()
	assert libswresample.version() > 0
}

fn test_resample_44k_mono_fltp_to_48k_stereo_s16() {
	libavutil.silence_logs()

	mut swr := libswresample.new_resampler(2, .s16, 48000, 1, .fltp, 44100) or {
		assert false, 'new_resampler failed: ${err}'
		return
	}
	defer {
		swr.free()
	}
	assert swr.is_initialized()

	mut in_frame := libavutil.new_audio_frame(1024, 44100, .fltp, 1) or {
		assert false, 'new_audio_frame (in) failed: ${err}'
		return
	}
	defer {
		in_frame.free()
	}
	in_frame.make_writable() or {
		assert false, 'make_writable failed: ${err}'
		return
	}

	unsafe {
		samples := &f32(in_frame.data(0))
		for i in 0 .. 1024 {
			samples[i] = 0.5
		}
	}

	expected_out := swr.out_samples(1024) or {
		assert false, 'out_samples failed: ${err}'
		return
	}
	assert expected_out >= 1100

	mut out_frame := libavutil.new_audio_frame(expected_out, 48000, .s16, 2) or {
		assert false, 'new_audio_frame (out) failed: ${err}'
		return
	}
	defer {
		out_frame.free()
	}
	out_frame.make_writable() or {
		assert false, 'out_frame.make_writable failed: ${err}'
		return
	}

	written := swr.convert(mut out_frame, &in_frame) or {
		assert false, 'swr.convert failed: ${err}'
		return
	}
	assert written > 1000
	assert swr.delay(48000) >= 0

	// Verify mono -> stereo upmixing and fltp (0.5) -> s16 (~16384) scaling after filter warmup
	unsafe {
		out_samples := &i16(out_frame.data(0))
		mid_idx := 512
		left := out_samples[mid_idx * 2]
		right := out_samples[mid_idx * 2 + 1]
		assert left > 10500 && left < 12500
		assert right == left
	}

	flushed := swr.flush(mut out_frame) or {
		assert false, 'swr.flush failed: ${err}'
		return
	}
	assert flushed >= 0
}
