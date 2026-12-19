module tests

import ffmpeg

fn test_ffmpeg_smoke_entrypoint() {
	report := ffmpeg.smoke() or {
		assert false, 'ffmpeg.smoke() failed: ${err}'
		return
	}
	assert report.opus_packets_encoded >= 11
}
