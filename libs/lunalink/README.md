# MoonVine/lunalink.v

A lightweight, driver-based Lavalink wrapper written in V for MoonVine (`libs/lunalink`).

## Features

- Lavalink v4 WebSocket client (`/v4/websocket`) with automatic reconnect and optional session resuming
- Typed node events (`on_ready`, `on_player_update`, `on_stats`, `on_track_start`, `on_track_end`, `on_track_exception`, `on_track_stuck`, `on_websocket_closed`, `on_disconnect`, `on_closed`, `on_error`, `on_raw`)
- Rainlink-inspired `Driver` interface for supporting Lavalink v3, NodeLink, or custom WS/REST audio servers
- Centralized `Client` manager that tracks nodes, guild players, and voice credentials, passes `node` and/or `player` to every event, and supports dropping individual listeners, entire events, players, and nodes from memory
- Pluggable `RestTransport` and `WsOpenFn` hooks for logging, proxies, custom dialers, and testing
- Thread-safe guild `Queue` system with history, loop modes (`.off`, `.track`, `.queue`), shuffle, skip/back, autoplay on `TrackEndEvent`, and both per-queue and node-level events
- Lavalink v4 REST client (`load_tracks`, `decode_track`, `decode_tracks`, `get_players`, `get_player`, `update_player`, `destroy_player`, `update_session`, `get_info`, `get_version`, `get_stats`)
- Ergonomic `Node` and `PlayerHandle` playback helpers
- Complete `vdoc` coverage on all public types, constants, functions, and methods

## Centralized `Client` (Multi-Node + Player/Event Tracking & Dropping)

Use `Client` when you want one manager to track nodes, guild players, voice credentials, and droppable event listeners across your bot:

```v
import libs.lunalink
import time

fn main() {
	// user_id is optional at init; set it later (e.g. inside Discord READY) via client.set_user_id(id).
	// You can also pass it up front: lunalink.new_client(user_id: 'YOUR_BOT_USER_ID')
	mut client := lunalink.new_client()
	client.set_user_id('YOUR_BOT_USER_ID')
	client.enable_queue_autoplay(true)

	// Register one or more nodes (including custom drivers)
	client.add_node(lunalink.NodeConfig{
		name:     'main'
		host:     '127.0.0.1'
		port:     2333
		password: 'youshallnotpass'
	})
	// client.add_node_with_driver(v3_cfg, LavalinkV3Driver{})

	// Node events include `ev.node`
	ready_id := client.on_ready(fn (ev lunalink.ClientReadyEvent) {
		mut node := ev.node
		println('[${node.config.name}] ready sid=${ev.event.session_id}')
		node.configure_resuming(true, 60) or { eprintln(err) }
	})
	client.on_closed(fn (ev lunalink.ClientClosedEvent) {
		// Emitted after all reconnect attempts fail; the node and its players are already removed.
		eprintln('[${ev.node.config.name}] closed after ${ev.event.attempts} attempt(s): ${ev.event.reason}')
	})

	// Player & Queue events include BOTH `ev.node` and `ev.player`
	client.on_track_start(fn (ev lunalink.ClientTrackStartEvent) {
		println('[${ev.node.config.name}/${ev.player.guild_id}] playing ${ev.event.track.info.title}')
	})
	client.on_track_exception(fn (ev lunalink.ClientTrackExceptionEvent) {
		mut player := ev.player
		eprintln('Track error in ${player.guild_id}, skipping...')
		player.skip() or { eprintln(err) }
	})
	client.on_queue_next(fn (ev lunalink.ClientQueueNextEvent) {
		println('Queue next in ${ev.player.guild_id}: ${ev.event.current.track.info.title}')
	})

	client.connect_all() or { panic(err) }
	time.sleep(500 * time.millisecond)

	// Feed Discord voice updates directly into Client
	// client.update_voice_state(guild_id, user_id, session_id, channel_id)
	// client.update_voice_server(guild_id, token, endpoint)

	// Create a player on the least-loaded connected node (pass '' for best_node)
	mut player := client.create_player('GUILD_ID', '') or { panic(err) }
	if mut node := client.best_node() {
		res := node.load_tracks('ytsearch:bad apple') or { panic(err) }
		if track := res.first_track() {
			player.enqueue(track, 'REQUESTER_ID') or { eprintln(err) }
		}
	}

	// Free memory when events, players, or nodes are no longer needed:
	client.drop_listener(ready_id)        // drop a single listener by ID
	client.drop_event(.raw)               // drop all listeners for one event kind
	client.drop_all_events()              // drop every listener across all events
	client.destroy_player('GUILD_ID') or {} // remote destroy + erase player, queue, and voice state
	// client.drop_player('GUILD_ID')     // local-only erase from memory
	client.remove_node('main')            // detach, close WS, and drop all players on that node
	client.close()                        // full shutdown and memory cleanup
}
```

## Full Example Implementation (Single Node + Discord Bot + Queue + Events)

```v
module main

import libs.discord.core
import libs.lunalink
import sync
import time

@[heap]
struct VoiceCache {
mut:
	states map[string]lunalink.VoiceState
	mu     sync.RwMutex
}

fn (mut vc VoiceCache) on_voice_state(mut node lunalink.Node, bot_id string, ev core.VoiceStateEvent) {
	if ev.user_id != bot_id {
		return
	}
	guild_id := ev.guild_id or { return }
	vc.mu.@lock()
	mut state := vc.states[guild_id] or { lunalink.VoiceState{} }
	state.session_id = ev.session_id
	state.channel_id = ev.channel_id
	vc.states[guild_id] = state
	vc.mu.unlock()

	if state.ready() {
		node.update_voice(guild_id, state) or { eprintln('voice update failed: ${err}') }
	}
}

fn (mut vc VoiceCache) on_voice_server(mut node lunalink.Node, ev core.VoiceServerEvent) {
	guild_id := ev.guild_id or { return }
	endpoint := ev.endpoint or { return }
	vc.mu.@lock()
	mut state := vc.states[guild_id] or { lunalink.VoiceState{} }
	state.token = ev.token
	state.endpoint = endpoint
	vc.states[guild_id] = state
	vc.mu.unlock()

	if state.ready() {
		node.update_voice(guild_id, state) or { eprintln('voice update failed: ${err}') }
	}
}

fn main() {
	bot_id := 'YOUR_BOT_USER_ID'
	guild_id := 'YOUR_GUILD_ID'
	requester_id := 'USER_ID'

	mut node := lunalink.new_node(lunalink.NodeConfig{
		name:     'main'
		host:     '127.0.0.1'
		port:     2333
		password: 'youshallnotpass'
		secure:   false
	}, bot_id)

	// Automatically play the next track when TrackEndEvent finishes/loadFails.
	node.enable_queue_autoplay(true)

	// Node lifecycle & player events
	node.on_ready(fn (ev lunalink.ReadyEvent) {
		println('[Lavalink] ready session_id=${ev.session_id} resumed=${ev.resumed}')
	})
	node.on_track_start(fn (ev lunalink.TrackStartEvent) {
		println('[Track] started in ${ev.guild_id}: ${ev.track.info.title} - ${ev.track.info.author}')
	})
	node.on_track_end(fn (ev lunalink.TrackEndEvent) {
		println('[Track] ended in ${ev.guild_id}: ${ev.track.info.title} (${ev.raw_reason})')
	})
	node.on_track_exception(fn (ev lunalink.TrackExceptionEvent) {
		eprintln('[Track] exception in ${ev.guild_id}: ${ev.exception.message or { ev.exception.cause }}')
	})
	node.on_track_stuck(fn (ev lunalink.TrackStuckEvent) {
		eprintln('[Track] stuck in ${ev.guild_id} for ${ev.threshold_ms}ms')
	})
	node.on_websocket_closed(fn (ev lunalink.WebSocketClosedEvent) {
		eprintln('[VoiceWS] closed in ${ev.guild_id}: ${ev.code} ${ev.reason} (remote=${ev.by_remote})')
	})
	node.on_closed(fn (ev lunalink.ClosedEvent) {
		eprintln('[Lavalink] closed after ${ev.attempts} attempt(s): ${ev.reason}')
	})
	node.on_error(fn (ev lunalink.ErrorEvent) {
		eprintln('[Lavalink] error: ${ev.message}')
	})

	// Global queue events (fires for every guild queue managed by this node)
	node.on_queue_add(fn (ev lunalink.QueueAddEvent) {
		println('[Queue] +${ev.tracks.len} track(s) in ${ev.guild_id} at index ${ev.position}')
	})
	node.on_queue_next(fn (ev lunalink.QueueNextEvent) {
		println('[Queue] next in ${ev.guild_id}: ${ev.current.track.info.title} (req=${ev.current.requester}, looped=${ev.looped})')
	})
	node.on_queue_empty(fn (ev lunalink.QueueEmptyEvent) {
		println('[Queue] empty in ${ev.guild_id}')
	})

	// Optional: connect Discord voice events using VoiceCache
	mut voices := &VoiceCache{}
	_ = voices // wire voices.on_voice_state / voices.on_voice_server into your Discord client

	// Start Lavalink WebSocket listener in the background.
	// Use node.connect_blocking() to block the current thread instead.
	node.connect() or { panic(err) }
	for node.get_session_id() == '' {
		time.sleep(100 * time.millisecond)
	}

	// Optional: enable session resuming for 60 seconds
	node.configure_resuming(true, 60) or { eprintln(err) }

	// Load tracks and enqueue them via PlayerHandle
	mut player := node.player(guild_id)
	res := node.load_tracks('ytsearch:lofi hip hop') or { panic(err) }
	match res.load_type {
		.track, .search {
			if track := res.first_track() {
				player.enqueue(track, requester_id) or { eprintln(err) }
			}
		}
		.playlist {
			info := res.playlist_info or { lunalink.PlaylistInfo{} }
			println('Loaded playlist: ${info.name} (${res.tracks.len} tracks)')
			player.enqueue_many(res.tracks, requester_id) or { eprintln(err) }
		}
		.empty {
			println('No matches found.')
		}
		.error {
			exc := res.exception or { lunalink.LoadException{} }
			eprintln('Load failed (${exc.severity}): ${exc.message or { exc.cause }}')
		}
	}

	// Per-guild queue controls & events
	mut q := player.queue()
	q.on_loop(fn (ev lunalink.QueueLoopEvent) {
		println('[GuildQueue] loop mode -> ${ev.mode}')
	})
	q.on_shuffle(fn (ev lunalink.QueueShuffleEvent) {
		println('[GuildQueue] shuffled ${ev.size} track(s)')
	})
	q.on_remove(fn (ev lunalink.QueueRemoveEvent) {
		println('[GuildQueue] removed #${ev.index}: ${ev.track.track.info.title}')
	})
	q.on_clear(fn (ev lunalink.QueueClearEvent) {
		println('[GuildQueue] cleared ${ev.removed} track(s)')
	})

	q.set_loop(.queue)
	q.shuffle()
	println('Queued: ${q.len()} tracks, total=${q.total_duration_ms()}ms')

	// Playback controlsPlayerNodesConfig
	player.set_volume(80) or { eprintln(err) }
	player.pause(true) or { eprintln(err) }
	player.pause(false) or { eprintln(err) }
	player.seek(15_000) or { eprintln(err) }
	player.set_filters(lunalink.Filters{
		timescale: lunalink.Timescale{
			speed: 1.15
			pitch: 1.05
		}
	}) or { eprintln(err) }

	// Skip / previous track using the queue
	player.skip() or { eprintln(err) }
	player.back() or { eprintln(err) }

	// Cleanup
	player.destroy() or { eprintln(err) }
	node.remove_queue(guild_id)
	node.close() or {}
}
```

## Queue System Reference

Every guild gets its own thread-safe `Queue` via `node.queue(guild_id)` or `player.queue()`:

| Method | Description | Event Emitted |
| --- | --- | --- |
| `q.add(track, requester)` | Appends one track to the end of the queue | `QueueAddEvent` |
| `q.add_many(tracks, requester)` | Appends multiple tracks in one batch | `QueueAddEvent` |
| `q.insert(index, track, requester)!` | Inserts a track at `index` (`0` = play next) | `QueueAddEvent` |
| `q.remove(index)!` | Removes and returns the track at `index` | `QueueRemoveEvent` |
| `q.move(from, to)!` | Moves an upcoming track to another slot | — |
| `q.shuffle()` | Randomly reorders upcoming tracks (Fisher-Yates) | `QueueShuffleEvent` |
| `q.clear()` | Removes all upcoming tracks (keeps `current` & history) | `QueueClearEvent` |
| `q.set_loop(mode)` | Sets `LoopMode` (`.off`, `.track`, `.queue`) | `QueueLoopEvent` |
| `q.next()` | Advances queue respecting `loop_mode` | `QueueNextEvent` / `QueueEmptyEvent` |
| `q.back()` | Steps back to the previous track in history | `QueueNextEvent` |
| `q.skip_to(index)!` | Jumps to upcoming track `index`, archiving skipped tracks | `QueueNextEvent` |
| `q.set_history_limit(limit)` | Caps playback history size (default `50`) | — |
| `q.reset()` | Silently clears `current`, upcoming tracks, and history | — |

`PlayerHandle` also wraps common queue-backed actions:

- `player.enqueue(track, requester)!` — adds track and starts playback immediately if `current` is `none`.
- `player.enqueue_many(tracks, requester)!` — adds multiple tracks and starts playback if idle.
- `player.skip()!` — advances and plays the next track (returning `QueueStep{ track: ?QueueTrack }`), or calls `stop()` when empty.
- `player.back()!` — goes back to the previous track and plays it if available (returning `QueueStep{ track: ?QueueTrack }`).

Enable automatic queue advancement with `node.enable_queue_autoplay(true)` (only triggers when `ev.reason.may_start_next()` is `true`, i.e., `.finished` or `.load_failed`).

> Note: `player.destroy()` destroys the remote player on Lavalink without deleting queue history. Call `node.remove_queue(guild_id)` when you want to discard the guild's queue.

## Custom Drivers (Lavalink v3 / NodeLink / Custom WS & REST)

Inspired by Rainlink's `AbstractDriver` pattern, `lunalink` separates protocol handling from `Node` via three extension layers:

1. **`Driver` interface** — Swap the entire protocol (Lavalink v4, Lavalink v3, NodeLink, or your own audio server).
   - `ws_url(config)` / `ws_headers(ctx)` customize the WebSocket endpoint and handshake headers (e.g. `Resume-Key` for v3 vs `Session-Id` for v4).
   - `decode_ws_event(raw)` translates incoming raw JSON frames into the unified `WsEvent` sum type (`ReadyEvent`, `PlayerUpdateEvent`, `StatsEvent`, `TrackStartEvent`, `TrackEndEvent`, `TrackExceptionEvent`, `TrackStuckEvent`, `WebSocketClosedEvent`, or `IgnoredEvent`).
   - Command methods receive `mut ctx DriverContext` with both `ctx.request(...)` (for REST-driven servers like Lavalink v4 / NodeLink) and `ctx.send_ws(...)` (for WS-driven servers like Lavalink v3).
   - `update_player`, `destroy_player`, and `update_session` are `mut:` on `Driver` so stateful drivers (like a v3 driver caching per-guild player state) work naturally.
   - Public helpers `parse_load_result(body)` and `encode_update_player_payload(params)` can be reused by v4-compatible drivers such as NodeLink.
2. **`RestTransport` interface** — Plug in a custom HTTP client, proxy, retry middleware, logger, or test mock via `node.set_rest_transport(transport)` or `new_rest_client_with_transport(config, transport)`.
3. **Custom WebSocket lifecycle** — Override socket creation/options via `node.set_ws_open(fn (url string, headers map[string]string) !&websocket.Client { ... })`, or bypass `Node`'s socket loop completely by feeding incoming frames to `node.dispatch_raw(raw)` and updating session state with `node.set_session_id(sid)`.

### Complete Custom Driver Example (Lavalink v3-style)

```v
module main

import json2
import libs.lunalink
import net.urllib

struct LavalinkV3Driver {
mut:
	players map[string]lunalink.Player
}

fn (_ LavalinkV3Driver) id() string {
	return 'lavalink/v3'
}

fn (_ LavalinkV3Driver) ws_url(config lunalink.NodeConfig) string {
	scheme := if config.secure { 'wss' } else { 'ws' }
	return '${scheme}://${config.host}:${config.port}/'
}

fn (_ LavalinkV3Driver) ws_headers(ctx lunalink.DriverContext) map[string]string {
	mut h := map[string]string{}
	h['Authorization'] = ctx.config.password
	h['User-Id'] = ctx.user_id
	h['Client-Name'] = ctx.config.effective_client_name()
	if ctx.session_id != '' {
		h['Resume-Key'] = ctx.session_id
	}
	return h
}

fn (_ LavalinkV3Driver) decode_ws_event(raw string) !lunalink.WsEvent {
	// Parse v3 frames (op: "stats", "playerUpdate", "event") into lunalink.WsEvent.
	// Return lunalink.IgnoredEvent{ op: op } for frames you don't need.
	env := json2.decode[map[string]json2.Any](raw)!
	op := (env['op'] or { return lunalink.IgnoredEvent{ op: '' } }).str()
	return match op {
		'stats' {
			json2.decode[lunalink.StatsEvent](raw)!
		}
		'playerUpdate' {
			json2.decode[lunalink.PlayerUpdateEvent](raw)!
		}
		else {
			lunalink.IgnoredEvent{
				op: op
			}
		}
	}
}

fn (_ LavalinkV3Driver) load_tracks(ctx lunalink.DriverContext, identifier string) !lunalink.LoadResult {
	encoded := urllib.query_escape(identifier)
	mut c := ctx
	res := c.request(.get, '/loadtracks?identifier=${encoded}', '', map[string]string{})!
	// Translate v3 loadType ("TRACK_LOADED", "PLAYLIST_LOADED", etc.) into LoadResult here.
	return lunalink.parse_load_result(res.body)
}

fn (_ LavalinkV3Driver) decode_track(ctx lunalink.DriverContext, encoded_track string) !lunalink.Track {
	encoded := urllib.query_escape(encoded_track)
	mut c := ctx
	res := c.request(.get, '/decodetrack?track=${encoded}', '', map[string]string{})!
	info := json2.decode[lunalink.TrackInfo](res.body)!
	return lunalink.Track{
		encoded: encoded_track
		info:    info
	}
}

fn (_ LavalinkV3Driver) decode_tracks(ctx lunalink.DriverContext, encoded_tracks []string) ![]lunalink.Track {
	mut c := ctx
	res := c.request(.post, '/decodetracks', json2.encode(encoded_tracks), map[string]string{})!
	return json2.decode[[]lunalink.Track](res.body)!
}

fn (d LavalinkV3Driver) get_players(_ lunalink.DriverContext) ![]lunalink.Player {
	mut out := []lunalink.Player{cap: d.players.len}
	for _, p in d.players {
		out << p
	}
	return out
}

fn (d LavalinkV3Driver) get_player(_ lunalink.DriverContext, guild_id string) !lunalink.Player {
	return d.players[guild_id] or { lunalink.Player{ guild_id: guild_id } }
}

fn (mut d LavalinkV3Driver) update_player(mut ctx lunalink.DriverContext, guild_id string, params lunalink.UpdatePlayerParams) !lunalink.Player {
	// Lavalink v3 sends player commands over WebSocket via ctx.send_ws(...)
	if voice := params.voice {
		ctx.send_ws('{"op":"voiceUpdate","guildId":"${guild_id}","sessionId":"${voice.session_id}","event":{"token":"${voice.token}","endpoint":"${voice.endpoint}"}}')!
	}
	if tr := params.track {
		if tr.stop {
			ctx.send_ws('{"op":"stop","guildId":"${guild_id}"}')!
		} else if encoded := tr.encoded {
			ctx.send_ws('{"op":"play","guildId":"${guild_id}","track":"${encoded}","noReplace":${params.no_replace}}')!
		}
	}
	if pos := params.position {
		ctx.send_ws('{"op":"seek","guildId":"${guild_id}","position":${pos}}')!
	}
	if vol := params.volume {
		ctx.send_ws('{"op":"volume","guildId":"${guild_id}","volume":${vol}}')!
	}
	if paused := params.paused {
		ctx.send_ws('{"op":"pause","guildId":"${guild_id}","pause":${paused}}')!
	}
	if filters := params.filters {
		ctx.send_ws('{"op":"filters","guildId":"${guild_id}",${json2.encode(filters).trim_left('{')}')!
	}
	current := d.players[guild_id] or { lunalink.Player{ guild_id: guild_id } }
	d.players[guild_id] = current
	return current
}

fn (mut d LavalinkV3Driver) destroy_player(mut ctx lunalink.DriverContext, guild_id string) ! {
	ctx.send_ws('{"op":"destroy","guildId":"${guild_id}"}')!
	d.players.delete(guild_id)
}

fn (mut _ LavalinkV3Driver) update_session(mut ctx lunalink.DriverContext, params lunalink.UpdateSessionParams) !lunalink.Session {
	timeout := params.timeout or { 60 }
	resuming := params.resuming or { true }
	if resuming && ctx.session_id != '' {
		ctx.send_ws('{"op":"configureResuming","key":"${ctx.session_id}","timeout":${timeout}}')!
	}
	return lunalink.Session{
		resuming: resuming
		timeout:  timeout
	}
}

fn (_ LavalinkV3Driver) get_info(ctx lunalink.DriverContext) !lunalink.Info {
	mut c := ctx
	res := c.request(.get, '/v3/info', '', map[string]string{})!
	return json2.decode[lunalink.Info](res.body)!
}

fn (_ LavalinkV3Driver) get_version(ctx lunalink.DriverContext) !string {
	mut c := ctx
	res := c.request(.get, '/version', '', map[string]string{})!
	return res.body.trim_space()
}

fn (_ LavalinkV3Driver) get_stats(ctx lunalink.DriverContext) !lunalink.StatsEvent {
	mut c := ctx
	res := c.request(.get, '/v3/stats', '', map[string]string{})!
	return json2.decode[lunalink.StatsEvent](res.body)!
}

fn use_custom_driver() {
	mut node := lunalink.new_node_with_driver(lunalink.NodeConfig{
		host:     '127.0.0.1'
		port:     2333
		password: 'youshallnotpass'
	}, 'YOUR_BOT_USER_ID', LavalinkV3Driver{})

	// Or swap on an existing node:
	// node.set_driver(LavalinkV3Driver{})

	// Lavalink v3 has no "ready" op, so set a resume key before connecting if needed:
	node.set_session_id('moonvine-resume-key')
	node.connect() or { panic(err) }
}
```

### Custom HTTP Transport (logging / proxy / mock)

```v
import libs.lunalink
import net.http

struct LoggingTransport {}

fn (mut _ LoggingTransport) do_request(req lunalink.HttpRequest) !http.Response {
	println('-> ${req.method} ${req.url}')
	mut base := lunalink.DefaultRestTransport{}
	return base.do_request(req)
}

// Attach to a node (or pass to new_rest_client_with_transport):
node.set_rest_transport(LoggingTransport{})
```

### Custom WebSocket Opener (`WsOpenFn`)

```v
import libs.lunalink
import net.websocket
import time

node.set_ws_open(fn (url string, headers map[string]string) !&websocket.Client {
	mut ws := websocket.new_client(url, websocket.ClientOpt{
		read_timeout:      time.infinite
		max_message_bytes: 16 * 1024 * 1024
		// proxy_url: 'http://127.0.0.1:8080'
	})!
	ws.logger.set_level(.disabled)
	for key, value in headers {
		if key.to_lower() == 'authorization' {
			ws.header.add(.authorization, value)
		} else {
			ws.header.add_custom(key, value)!
		}
	}
	return ws
})
```

## REST-Only Usage

You can use `RestClient` directly without opening a WebSocket:

```v
rest := lunalink.new_rest_client(lunalink.NodeConfig{
	host:     '127.0.0.1'
	port:     2333
	password: 'youshallnotpass'
})

version := rest.get_version()!
info := rest.get_info()!
stats := rest.get_stats()!
println('Lavalink ${version}, sources=${info.source_managers}, players=${stats.players}')
```
