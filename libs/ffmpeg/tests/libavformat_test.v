module tests

import libs.ffmpeg.libavutil
import libs.ffmpeg.libavcodec
import libs.ffmpeg.libavformat

struct MemReader {
	data []u8
mut:
	pos int
}

fn mem_read_cb(opaque voidptr, buf &u8, buf_size i32) i32 {
	mut r := unsafe { &MemReader(opaque) }
	rem := r.data.len - r.pos
	if rem <= 0 {
		return libavcodec.averror_eof
	}
	n := if int(buf_size) < rem { int(buf_size) } else { rem }
	unsafe {
		C.memcpy(buf, &r.data[r.pos], uint(n))
	}
	r.pos += n
	return i32(n)
}

fn mem_seek_cb(opaque voidptr, offset i64, whence i32) i64 {
	mut r := unsafe { &MemReader(opaque) }
	if whence == libavformat.avseek_size {
		return i64(r.data.len)
	}
	mut next := i64(0)
	match whence {
		0 { next = offset } // SEEK_SET
		1 { next = i64(r.pos) + offset } // SEEK_CUR
		2 { next = i64(r.data.len) + offset } // SEEK_END
		else { return -1 }
	}
	if next < 0 || next > i64(r.data.len) {
		return -1
	}
	r.pos = int(next)
	return next
}

fn build_test_wav(sample_rate u32, channels u16, num_samples u32) []u8 {
	bytes_per_sample := u32(2)
	data_size := num_samples * u32(channels) * bytes_per_sample
	riff_size := 36 + data_size
	byte_rate := sample_rate * u32(channels) * bytes_per_sample
	block_align := channels * u16(bytes_per_sample)

	mut buf := []u8{cap: int(44 + data_size)}
	buf << 'RIFF'.bytes()
	buf << [u8(riff_size), u8(riff_size >> 8), u8(riff_size >> 16), u8(riff_size >> 24)]
	buf << 'WAVEfmt '.bytes()
	buf << [u8(16), 0, 0, 0] // PCM chunk size
	buf << [u8(1), 0] // AudioFormat = 1 (PCM)
	buf << [u8(channels), u8(channels >> 8)]
	buf << [u8(sample_rate), u8(sample_rate >> 8), u8(sample_rate >> 16), u8(sample_rate >> 24)]
	buf << [u8(byte_rate), u8(byte_rate >> 8), u8(byte_rate >> 16), u8(byte_rate >> 24)]
	buf << [u8(block_align), u8(block_align >> 8)]
	buf << [u8(16), 0] // BitsPerSample = 16
	buf << 'data'.bytes()
	buf << [u8(data_size), u8(data_size >> 8), u8(data_size >> 16), u8(data_size >> 24)]

	for i in 0 .. int(num_samples * u32(channels)) {
		s := i16((i % 128) * 100)
		buf << u8(u16(s) & 0xff)
		buf << u8((u16(s) >> 8) & 0xff)
	}
	return buf
}

fn test_libavformat_version_and_network() {
	libavutil.silence_logs()
	assert libavformat.version() > 0
	libavformat.network_init() or {
		assert false, 'network_init failed: ${err}'
		return
	}
	libavformat.network_deinit()
}

fn test_custom_io_wav_demux_and_seek() {
	libavutil.silence_logs()

	// 1 second of 48 kHz stereo 16-bit PCM WAV in memory
	wav_bytes := build_test_wav(48000, 2, 48000)
	mut reader := MemReader{
		data: wav_bytes
	}

	mut io := libavformat.new_custom_io(4096, &reader, mem_read_cb, unsafe { nil }, mem_seek_cb) or {
		assert false, 'new_custom_io failed: ${err}'
		return
	}
	defer {
		io.free()
	}

	mut fmt := libavformat.open_custom_input(&io) or {
		assert false, 'open_custom_input failed: ${err}'
		return
	}
	defer {
		fmt.close()
	}

	assert fmt.nb_streams() == 1
	info := fmt.find_best_audio_stream() or {
		assert false, 'find_best_audio_stream failed: ${err}'
		return
	}
	assert info.codec_id == .pcm_s16le
	assert info.sample_rate == 48000
	assert info.channels == 2
	assert info.duration_ms >= 990 && info.duration_ms <= 1010

	mut pkt := libavcodec.new_packet() or {
		assert false, 'new_packet failed: ${err}'
		return
	}
	defer {
		pkt.free()
	}

	got := fmt.read_packet(mut pkt) or {
		assert false, 'read_packet failed: ${err}'
		return
	}
	assert got
	assert pkt.size() > 0

	// Seek to 500 ms and read again
	fmt.seek_ms(info.stream_index, 500) or {
		assert false, 'seek_ms failed: ${err}'
		return
	}
	got_after_seek := fmt.read_packet(mut pkt) or {
		assert false, 'read_packet after seek failed: ${err}'
		return
	}
	assert got_after_seek
	assert pkt.size() > 0
}
