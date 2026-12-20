module libavcodec

import libs.ffmpeg.libavutil

// Packet wraps an FFmpeg AVPacket handle holding compressed media data.
pub struct Packet {
pub mut:
	ptr &C.AVPacket = unsafe { nil }
}

// new_packet allocates an empty AVPacket handle.
pub fn new_packet() !Packet {
	pkt := C.av_packet_alloc()
	if pkt == unsafe { nil } {
		return error('av_packet_alloc failed')
	}
	return Packet{
		ptr: pkt
	}
}

// data returns the raw pointer to the packet payload bytes.
pub fn (p &Packet) data() &u8 {
	return C.vff_packet_data(p.ptr)
}

// size returns the packet payload length in bytes.
pub fn (p &Packet) size() int {
	return int(C.vff_packet_size(p.ptr))
}

// pts returns the packet's presentation timestamp.
pub fn (p &Packet) pts() i64 {
	return C.vff_packet_pts(p.ptr)
}

// set_pts sets the packet's presentation timestamp.
pub fn (mut p Packet) set_pts(pts i64) {
	C.vff_packet_set_pts(p.ptr, pts)
}

// dts returns the packet's decompression timestamp.
pub fn (p &Packet) dts() i64 {
	return C.vff_packet_dts(p.ptr)
}

// set_dts sets the packet's decompression timestamp.
pub fn (mut p Packet) set_dts(dts i64) {
	C.vff_packet_set_dts(p.ptr, dts)
}

// duration returns the packet duration in stream time base units.
pub fn (p &Packet) duration() i64 {
	return C.vff_packet_duration(p.ptr)
}

// set_duration sets the packet duration in stream time base units.
pub fn (mut p Packet) set_duration(duration i64) {
	C.vff_packet_set_duration(p.ptr, duration)
}

// stream_index returns the index of the stream this packet belongs to.
pub fn (p &Packet) stream_index() int {
	return int(C.vff_packet_stream_index(p.ptr))
}

// set_stream_index assigns the packet to stream index idx.
pub fn (mut p Packet) set_stream_index(idx int) {
	C.vff_packet_set_stream_index(p.ptr, i32(idx))
}

// bytes returns an owned copy of the packet's payload bytes.
pub fn (p &Packet) bytes() []u8 {
	sz := p.size()
	ptr := p.data()
	if ptr == unsafe { nil } || sz <= 0 {
		return []u8{}
	}
	mut out := []u8{len: sz}
	unsafe {
		C.memcpy(out.data, ptr, uint(sz))
	}
	return out
}

// set_bytes replaces the packet contents with a newly allocated copy of buf.
pub fn (mut p Packet) set_bytes(buf []u8) ! {
	p.unref()
	res := C.av_new_packet(p.ptr, i32(buf.len))
	libavutil.check_err(res, 'av_new_packet')!
	if buf.len > 0 {
		unsafe {
			C.memcpy(p.data(), buf.data, uint(buf.len))
		}
	}
}

// unref releases the packet's buffer reference without freeing the AVPacket itself.
pub fn (mut p Packet) unref() {
	if p.ptr != unsafe { nil } {
		C.av_packet_unref(p.ptr)
	}
}

// free releases the underlying AVPacket and sets ptr to nil.
pub fn (mut p Packet) free() {
	if p.ptr != unsafe { nil } {
		C.av_packet_free(&p.ptr)
		p.ptr = unsafe { nil }
	}
}
