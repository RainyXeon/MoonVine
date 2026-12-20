module voice

import strings
import time

// VoiceLogLevel classifies the severity of a VoiceLogEvent.
pub enum VoiceLogLevel {
	dbg
	info
	warn
	err
}

// VoiceLogEvent represents a structured log entry emitted by a VoiceConnection.
pub struct VoiceLogEvent {
pub:
	level      VoiceLogLevel
	guild_id   string
	channel_id string
	ssrc       u32
	message    string
	ts_ms      i64
}

// VoiceLogHandler receives structured log events from a VoiceConnection.
pub type VoiceLogHandler = fn (VoiceLogEvent)

fn sanitize_log_msg(msg string) string {
	mut out := strings.new_builder(msg.len)
	for ch in msg {
		match ch {
			`\n` { out.write_string('\\n') }
			`\r` { out.write_string('\\r') }
			`\t` { out.write_string('\\t') }
			0x1b { out.write_string('\\x1b') }
			else {
				if ch < 0x20 || ch == 0x7f {
					out.write_string('\\x${int(ch):02x}')
				} else {
					out.write_u8(ch)
				}
			}
		}
	}
	return out.str()
}

fn (conn &VoiceConnection) log_at(level VoiceLogLevel, msg string) {
	if level == .dbg && !conn.debug {
		return
	}
	cb := conn.on_log or { return }
	cb(VoiceLogEvent{
		level:      level
		guild_id:   conn.guild_id
		channel_id: conn.channel_id
		ssrc:       conn.ssrc
		message:    sanitize_log_msg(msg)
		ts_ms:      time.now().unix_milli()
	})
}
