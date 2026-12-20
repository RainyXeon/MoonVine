module main

import libs.discord.voice
import sync
import time

enum LogLevel {
	dbg
	info
	warn
	err
}

fn bot_log(level LogLevel, msg string) {
	ts := time.now().format_ss_milli()
	tag := match level {
		.dbg { 'DBG' }
		.info { 'INF' }
		.warn { 'WRN' }
		.err { 'ERR' }
	}
	line := '${ts} [${tag}] [bot] ${msg}'
	if level == .err || level == .warn {
		eprintln(line)
	} else {
		println(line)
	}
}

struct PendingPlay {
	kind   voice.MediaKind
	source string
}

struct Bot {
mut:
	mtx           sync.Mutex
	user_id       string
	configs       map[string]voice.VoiceConfig
	user_channels map[string]string
	pending_plays map[string]PendingPlay
	connections   map[string]&voice.VoiceConnection
}

fn (mut b Bot) get_connection(guild_id string) ?&voice.VoiceConnection {
	b.mtx.@lock()
	defer { b.mtx.unlock() }
	conn := b.connections[guild_id] or { return none }
	if conn == unsafe { nil } {
		return none
	}
	return conn
}

fn (b Bot) collect_unlocked(guild_id string, channel_id string) []string {
	mut users := []string{}
	prefix := '${guild_id}:'
	for key, ch in b.user_channels {
		if key.starts_with(prefix) && ch == channel_id {
			users << key.all_after(prefix)
		}
	}
	return users
}

fn (mut b Bot) flush_pending_play(guild_id string, mut conn voice.VoiceConnection) {
	b.mtx.@lock()
	pending := b.pending_plays[guild_id] or {
		b.mtx.unlock()
		return
	}
	b.pending_plays.delete(guild_id)
	b.mtx.unlock()

	if pending.source == '' {
		return
	}
	conn.play(pending.kind, pending.source) or {
		bot_log(.err, 'deferred play failed (guild=${guild_id}): ${err}')
	}
}

fn (mut b Bot) maybe_connect(guild_id string) {
	b.mtx.@lock()
	mut cfg := b.configs[guild_id] or {
		b.mtx.unlock()
		return
	}
	if !cfg.ready() {
		b.mtx.unlock()
		return
	}
	if existing := b.connections[guild_id] {
		if existing.connected && existing.channel_id == cfg.channel_id {
			b.mtx.unlock()
			return
		}
	}

	cfg.initial_user_ids = b.collect_unlocked(guild_id, cfg.channel_id)
	mut pending := cfg
	pending.token = ''
	b.configs[guild_id] = pending
	b.mtx.unlock()

	spawn fn [mut b, cfg] () {
		mut conn := voice.new_voice_connection(cfg) or {
			bot_log(.err, 'connect failed (guild=${cfg.guild_id}, channel=${cfg.channel_id}): ${err}')
			return
		}
		conn.on_log = fn (ev voice.VoiceLogEvent) {
			level := match ev.level {
				.dbg { 'DBG' }
				.info { 'INF' }
				.warn { 'WRN' }
				.err { 'ERR' }
			}
			println('[${ev.ts_ms}] [${level}] [voice g=${ev.guild_id} c=${ev.channel_id} ssrc=${ev.ssrc}] ${ev.message}')
		}
		conn.on_event = fn [mut b, mut conn] (ev voice.VoiceEvent) {
			match ev.kind {
				.ready {
					b.flush_pending_play(ev.guild_id, mut conn)
				}
				.disconnected {
					bot_log(.warn, 'voice disconnected (guild=${ev.guild_id}, channel=${ev.channel_id})')
				}
				.stream_eof {
					bot_log(.info, 'stream finished (guild=${ev.guild_id})')
				}
				.stream_error {
					bot_log(.err, 'stream error (guild=${ev.guild_id}): ${ev.error}')
				}
			}
		}

		conn.connect() or {
			bot_log(.err, 'connect failed (guild=${cfg.guild_id}, channel=${cfg.channel_id}): ${err}')
			return
		}

		b.mtx.@lock()
		if old := b.connections[cfg.guild_id] {
			if old != conn {
				old.close()
			}
		}
		b.connections[cfg.guild_id] = conn
		ready := conn.dave_ready
		b.mtx.unlock()

		bot_log(.info, 'voice active (guild=${cfg.guild_id}, channel=${cfg.channel_id}, ssrc=${conn.ssrc}, dave_ready=${ready})')
	}()
}
