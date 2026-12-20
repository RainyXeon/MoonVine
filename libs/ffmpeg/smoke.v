module ffmpeg

import libs.ffmpeg.libavcodec
import libs.ffmpeg.libavfilter
import libs.ffmpeg.libavformat
import libs.ffmpeg.libavutil
import libs.ffmpeg.libswresample
import time

// SmokeReport summarizes library versions and encoding stats from an in-memory FFmpeg smoke test.
pub struct SmokeReport {
pub:
	libavutil_version     u32
	libswresample_version u32
	libavcodec_version    u32
	libavformat_version   u32
	libavfilter_version   u32
	opus_packets_encoded  int
	elapsed_ms            i64
}

fn fmt_ver(v u32) string {
	return '${(v >> 16) & 0xff}.${(v >> 8) & 0xff}.${v & 0xff}'
}

struct SmokeMemReader {
	data []u8
mut:
	pos int
}

fn smoke_read_cb(opaque voidptr, buf &u8, buf_size i32) i32 {
	mut r := unsafe { &SmokeMemReader(opaque) }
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

fn smoke_seek_cb(opaque voidptr, offset i64, whence i32) i64 {
	mut r := unsafe { &SmokeMemReader(opaque) }
	if whence == libavformat.avseek_size {
		return i64(r.data.len)
	}
	mut next := i64(0)
	match whence {
		0 { next = offset }
		1 { next = i64(r.pos) + offset }
		2 { next = i64(r.data.len) + offset }
		else { return -1 }
	}
	if next < 0 || next > i64(r.data.len) {
		return -1
	}
	r.pos = int(next)
	return next
}

fn build_smoke_wav(sample_rate u32, channels u16, num_samples u32) []u8 {
	bytes_per_sample := u32(2)
	data_size := num_samples * u32(channels) * bytes_per_sample
	riff_size := 36 + data_size
	byte_rate := sample_rate * u32(channels) * bytes_per_sample
	block_align := channels * u16(bytes_per_sample)

	mut buf := []u8{cap: int(44 + data_size)}
	buf << 'RIFF'.bytes()
	buf << [u8(riff_size), u8(riff_size >> 8), u8(riff_size >> 16), u8(riff_size >> 24)]
	buf << 'WAVEfmt '.bytes()
	buf << [u8(16), 0, 0, 0]
	buf << [u8(1), 0]
	buf << [u8(channels), u8(channels >> 8)]
	buf << [u8(sample_rate), u8(sample_rate >> 8), u8(sample_rate >> 16), u8(sample_rate >> 24)]
	buf << [u8(byte_rate), u8(byte_rate >> 8), u8(byte_rate >> 16), u8(byte_rate >> 24)]
	buf << [u8(block_align), u8(block_align >> 8)]
	buf << [u8(16), 0]
	buf << 'data'.bytes()
	buf << [u8(data_size), u8(data_size >> 8), u8(data_size >> 16), u8(data_size >> 24)]

	for i in 0 .. int(num_samples * u32(channels)) {
		s := i16(((i % 96) - 48) * 300)
		buf << u8(u16(s) & 0xff)
		buf << u8((u16(s) >> 8) & 0xff)
	}
	return buf
}

struct SmokeStats {
mut:
	opus_packets int
	opus_bytes   int
	next_pts     i64
}

fn smoke_resample_to_fifo(mut swr libswresample.Resampler, filt_frame &libavutil.Frame, mut fifo libavutil.AudioFifo) ! {
	cap := swr.out_samples(filt_frame.nb_samples()) or { 2048 }
	mut resamp_frame := libavutil.new_audio_frame(cap, 48000, .s16, 2)!
	defer {
		resamp_frame.free()
	}
	resamp_frame.make_writable()!
	written := swr.convert(mut resamp_frame, filt_frame)!
	if written > 0 {
		in_planes := [resamp_frame.data(0)]
		fifo.write(&voidptr(in_planes.data), written)!
	}
}

fn smoke_drain_opus_packets(mut enc libavcodec.CodecContext, mut out_pkt libavcodec.Packet, mut stats SmokeStats) ! {
	for {
		if !enc.receive_packet(mut out_pkt)! {
			break
		}
		pkt_len := out_pkt.bytes().len
		if pkt_len > 0 {
			stats.opus_packets++
			stats.opus_bytes += pkt_len
		}
	}
}

fn smoke_drain_fifo(mut fifo libavutil.AudioFifo, mut enc libavcodec.CodecContext, mut out_pkt libavcodec.Packet, mut stats SmokeStats) ! {
	for fifo.size() >= 960 {
		mut opus_in := libavutil.new_audio_frame(960, 48000, .s16, 2)!
		opus_in.make_writable() or {
			opus_in.free()
			return err
		}
		out_planes := [opus_in.data(0)]
		fifo.read(&voidptr(out_planes.data), 960) or {
			opus_in.free()
			return err
		}
		opus_in.set_pts(stats.next_pts)
		stats.next_pts += 960

		enc.send_frame(&opus_in) or {
			opus_in.free()
			return err
		}
		opus_in.free()

		smoke_drain_opus_packets(mut enc, mut out_pkt, mut stats)!
	}
}

// smoke verifies all 5 FFmpeg modules link cleanly and runs a full
// demux -> decode -> filter -> resample -> Opus encode pipeline in memory.
pub fn smoke() !SmokeReport {
	sw := time.new_stopwatch()
	libavutil.silence_logs()

	u_ver := libavutil.version()
	r_ver := libswresample.version()
	c_ver := libavcodec.version()
	f_ver := libavformat.version()
	flt_ver := libavfilter.version()
	if u_ver == 0 || r_ver == 0 || c_ver == 0 || f_ver == 0 || flt_ver == 0 {
		return error('one or more FFmpeg libraries reported version 0')
	}
	println('[ffmpeg:smoke] versions: avutil=${fmt_ver(u_ver)}, swresample=${fmt_ver(r_ver)}, avcodec=${fmt_ver(c_ver)}, avformat=${fmt_ver(f_ver)}, avfilter=${fmt_ver(flt_ver)}')

	// 1. Demux 0.25s of 44.1 kHz mono WAV via libavformat custom IO
	wav_bytes := build_smoke_wav(44100, 1, 11025)
	mut reader := SmokeMemReader{
		data: wav_bytes
	}
	mut io := libavformat.new_custom_io(4096, &reader, smoke_read_cb, unsafe { nil }, smoke_seek_cb)!
	defer {
		io.free()
	}

	mut fmt := libavformat.open_custom_input(&io)!
	defer {
		fmt.close()
	}

	stream_info := fmt.find_best_audio_stream()!
	par := fmt.stream_codecpar(stream_info.stream_index) or {
		return error('missing codecpar for audio stream ${stream_info.stream_index}')
	}
	println('[ffmpeg:smoke] [1/5] libavformat demuxed stream #${stream_info.stream_index} (${stream_info.sample_rate}Hz, ${stream_info.channels}ch, ${wav_bytes.len} bytes)')

	// 2. Decode PCM via libavcodec
	decoder := libavcodec.find_decoder(stream_info.codec_id) or {
		return error('decoder not found for ${libavcodec.codec_id_name(stream_info.codec_id)}')
	}
	mut dec := libavcodec.new_codec_context(decoder)!
	defer {
		dec.free()
	}
	dec.apply_parameters(par)!
	dec.open(decoder)!
	println('[ffmpeg:smoke] [2/5] libavcodec opened PCM decoder (${libavcodec.codec_id_name(stream_info.codec_id)})')

	// 3. DSP filter graph via libavfilter (volume + EQ)
	mut fg := libavfilter.new_audio_filter_graph(
		in_sample_rate:  44100
		in_sample_fmt:   .s16
		in_channels:     1
		out_sample_rate: 44100
		out_sample_fmt:  .fltp
		out_channels:    2
		filter_descr:    'volume=0.8,equalizer=f=80:width_type=h:width=60:g=3'
	)!
	defer {
		fg.free()
	}
	println('[ffmpeg:smoke] [3/5] libavfilter initialized DSP graph (volume + equalizer)')

	// 4. Resample to 48 kHz stereo s16 via libswresample
	mut swr := libswresample.new_resampler(2, .s16, 48000, 2, .fltp, 44100)!
	defer {
		swr.free()
	}
	println('[ffmpeg:smoke] [4/5] libswresample initialized resampler (44.1kHz fltp -> 48kHz s16)')

	// 5. Encode 20ms Opus frames via libavcodec
	mut enc := libavcodec.new_opus_encoder(128000)!
	defer {
		enc.free()
	}
	println('[ffmpeg:smoke] [5/5] libavcodec opened libopus encoder (128kbps, 48kHz stereo)')

	mut fifo := libavutil.new_audio_fifo(.s16, 2, 4096)!
	defer {
		fifo.free()
	}

	mut in_pkt := libavcodec.new_packet()!
	defer {
		in_pkt.free()
	}
	mut out_pkt := libavcodec.new_packet()!
	defer {
		out_pkt.free()
	}
	mut dec_frame := libavutil.new_frame()!
	defer {
		dec_frame.free()
	}
	mut filt_frame := libavutil.new_frame()!
	defer {
		filt_frame.free()
	}

	mut stats := SmokeStats{}
	for {
		if !fmt.read_packet(mut in_pkt)! {
			break
		}
		if in_pkt.stream_index() != stream_info.stream_index {
			continue
		}

		dec.send_packet(&in_pkt)!
		for {
			if !dec.receive_frame(mut dec_frame)! {
				break
			}
			fg.push_frame(&dec_frame)!
			for {
				if !fg.pull_frame(mut filt_frame)! {
					break
				}
				smoke_resample_to_fifo(mut swr, &filt_frame, mut fifo)!
				smoke_drain_fifo(mut fifo, mut enc, mut out_pkt, mut stats)!
			}
		}
	}

	enc.send_frame(&libavutil.Frame{}) or {}
	smoke_drain_opus_packets(mut enc, mut out_pkt, mut stats) or {}

	if stats.opus_packets < 11 {
		return error('expected at least 11 Opus packets from 0.25s audio, got ${stats.opus_packets}')
	}

	elapsed := sw.elapsed().milliseconds()
	println('[ffmpeg:smoke] OK in ${elapsed}ms (${stats.opus_packets} Opus packets, ${stats.opus_bytes} bytes encoded)')

	return SmokeReport{
		libavutil_version:     u_ver
		libswresample_version: r_ver
		libavcodec_version:    c_ver
		libavformat_version:   f_ver
		libavfilter_version:   flt_ver
		opus_packets_encoded:  stats.opus_packets
		elapsed_ms:            elapsed
	}
}
