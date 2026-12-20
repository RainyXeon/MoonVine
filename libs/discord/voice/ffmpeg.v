module voice

import libs.ffmpeg.libavcodec

// MediaKind identifies the type of media source passed to play() or resolve_ffmpeg_input().
pub enum MediaKind {
	uri
	file
	data
}

// parse_media_kind parses a user-supplied source kind alias into a MediaKind.
pub fn parse_media_kind(raw string) ?MediaKind {
	return match raw.to_lower() {
		'uri', 'url', 'http', 'https' { .uri }
		'file', 'path' { .file }
		'data' { .data }
		else { none }
	}
}

// resolve_ffmpeg_input normalizes and validates a media source string for FFmpeg input opening.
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
		pkt_bytes := out_pkt.bytes()
		if pkt_bytes.len > 0 && !send_fn(pkt_bytes) {
			return false
		}
	}
}
