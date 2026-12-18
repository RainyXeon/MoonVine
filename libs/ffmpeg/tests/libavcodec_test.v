module tests

import libs.ffmpeg.libavutil
import libs.ffmpeg.libavcodec

fn test_libavcodec_version_and_decoders() {
	libavutil.silence_logs()
	assert libavcodec.version() > 0

	required := [
		libavcodec.AVCodecID.mp3,
		.aac,
		.flac,
		.vorbis,
		.opus,
		.pcm_s16le,
	]
	for id in required {
		dec := libavcodec.find_decoder(id) or {
			assert false, 'missing decoder for ${libavcodec.codec_id_name(id)}'
			return
		}
		assert libavcodec.codec_name(dec).len > 0
	}

	assert libavcodec.find_encoder_by_name('libopus') != none
}

fn test_packet_bytes_roundtrip() {
	mut pkt := libavcodec.new_packet() or {
		assert false, 'new_packet failed: ${err}'
		return
	}
	defer {
		pkt.free()
	}

	payload := [u8(0xf8), 0xff, 0xfe]
	pkt.set_bytes(payload) or {
		assert false, 'set_bytes failed: ${err}'
		return
	}
	pkt.set_pts(960)
	pkt.set_dts(960)
	pkt.set_duration(960)
	pkt.set_stream_index(0)

	assert pkt.size() == 3
	assert pkt.pts() == 960
	assert pkt.dts() == 960
	assert pkt.duration() == 960
	assert pkt.stream_index() == 0
	assert pkt.bytes() == payload
}

fn test_opus_encode_decode_roundtrip() {
	mut enc := libavcodec.new_opus_encoder(128000) or {
		assert false, 'new_opus_encoder failed: ${err}'
		return
	}
	defer {
		enc.free()
	}
	assert enc.is_open()
	assert enc.sample_rate() == 48000
	assert enc.channels() == 2

	mut dec := libavcodec.new_opus_decoder_from(&enc) or {
		assert false, 'new_opus_decoder_from failed: ${err}'
		return
	}
	defer {
		dec.free()
	}
	assert dec.is_open()

	mut in_frame := libavutil.new_audio_frame(960, 48000, .s16, 2) or {
		assert false, 'new_audio_frame failed: ${err}'
		return
	}
	defer {
		in_frame.free()
	}

	mut pkt := libavcodec.new_packet() or {
		assert false, 'new_packet failed: ${err}'
		return
	}
	defer {
		pkt.free()
	}

	mut out_frame := libavutil.new_frame() or {
		assert false, 'new_frame failed: ${err}'
		return
	}
	defer {
		out_frame.free()
	}

	mut total_packets := 0
	mut total_decoded_samples := 0
	mut saw_full_frame := false

	// Send 3 frames (2880 samples) so Opus emits full 960-sample frames past its 312-sample lookahead
	for f in 0 .. 3 {
		in_frame.make_writable() or {
			assert false, 'make_writable failed: ${err}'
			return
		}
		in_frame.set_pts(i64(f * 960))

		unsafe {
			samples := &i16(in_frame.data(0))
			for i in 0 .. 960 * 2 {
				samples[i] = i16(((i + f * 17) % 64) * 128)
			}
		}

		assert enc.send_frame(&in_frame) or { false }
		for {
			if !(enc.receive_packet(mut pkt) or { false }) {
				break
			}
			total_packets++
			assert pkt.bytes().len > 0

			assert dec.send_packet(&pkt) or { false }
			for {
				if !(dec.receive_frame(mut out_frame) or { false }) {
					break
				}
				assert out_frame.sample_rate() == 48000
				assert out_frame.channels() == 2
				if out_frame.nb_samples() == 960 {
					saw_full_frame = true
				}
				total_decoded_samples += out_frame.nb_samples()
			}
		}
	}

	enc.flush_encoder() or {
		assert false, 'flush_encoder failed: ${err}'
		return
	}
	for {
		if !(enc.receive_packet(mut pkt) or { false }) {
			break
		}
		total_packets++
		assert pkt.bytes().len > 0

		assert dec.send_packet(&pkt) or { false }
		for {
			if !(dec.receive_frame(mut out_frame) or { false }) {
				break
			}
			assert out_frame.sample_rate() == 48000
			assert out_frame.channels() == 2
			if out_frame.nb_samples() == 960 {
				saw_full_frame = true
			}
			total_decoded_samples += out_frame.nb_samples()
		}
	}

	dec.flush_decoder() or {
		assert false, 'flush_decoder failed: ${err}'
		return
	}
	for {
		if !(dec.receive_frame(mut out_frame) or { false }) {
			break
		}
		total_decoded_samples += out_frame.nb_samples()
	}

	assert total_packets > 0
	assert saw_full_frame
	assert total_decoded_samples > 0
}
