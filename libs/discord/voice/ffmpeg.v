module voice

import time
import libs.ffmpeg.libavcodec
import libs.ffmpeg.libavformat
import libs.ffmpeg.libavutil
import libs.ffmpeg.libswresample

enum FrameEvent {
	frame
	underrun
	eof
}

struct QueuedFrame {
	event FrameEvent
	data  []u8
}

pub enum MediaKind {
	uri
	file
	data
}

pub fn parse_media_kind(raw string) ?MediaKind {
	return match raw.to_lower() {
		'uri', 'url', 'http', 'https' { .uri }
		'file', 'path' { .file }
		'data' { .data }
		else { none }
	}
}

pub fn resolve_ffmpeg_input(kind MediaKind, source string) !string {
	trimmed := source.trim_space()
	if trimmed == '' {
		return error('empty media source')
	}
	return match kind {
		.file {
			if trimmed.starts_with('file://') { trimmed[7..] } else { trimmed }
		}
		.data {
			if !trimmed.starts_with('data:') {
				return error('expected data: URI for data source')
			}
			trimmed
		}
		.uri {
			trimmed
		}
	}
}

fn drain_encoded_packets(mut enc libavcodec.CodecContext, mut out_pkt libavcodec.Packet, send_fn fn ([]u8) bool) bool {
	for {
		more := enc.receive_packet(mut out_pkt) or { return true }
		if !more {
			return true
		}
		// Replace this with your Packet's actual byte-slice method/field (e.g. data/size).
		pkt_bytes := out_pkt.bytes()
		if pkt_bytes.len > 0 && !send_fn(pkt_bytes) {
			return false
		}
	}
}
