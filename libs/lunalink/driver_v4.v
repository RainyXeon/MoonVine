module lunalink

import json2

// LavalinkV4Driver is the default Driver implementation for Lavalink v4 servers.
pub struct LavalinkV4Driver {}

// new_lavalink_v4_driver constructs a Driver targeting Lavalink v4.
pub fn new_lavalink_v4_driver() LavalinkV4Driver {
	return LavalinkV4Driver{}
}

// id returns the unique identifier for the Lavalink v4 driver.
pub fn (_ LavalinkV4Driver) id() string {
	return 'lavalink@v4'
}

// ws_url returns the Lavalink v4 WebSocket endpoint URL.
pub fn (_ LavalinkV4Driver) ws_url(config NodeConfig) string {
	return config.ws_url()
}

// ws_headers builds the Lavalink v4 WebSocket handshake headers.
pub fn (_ LavalinkV4Driver) ws_headers(ctx DriverContext) map[string]string {
	mut headers := map[string]string{}
	headers['Authorization'] = ctx.config.password
	headers['User-Id'] = ctx.user_id
	headers['Client-Name'] = ctx.config.effective_client_name()
	if ctx.session_id != '' {
		headers['Session-Id'] = ctx.session_id
	}
	return headers
}

struct WsEnvelope {
	op         string
	event_type string @[json: 'type']
}

struct RawTrackEndEvent {
	guild_id string @[json: 'guildId']
	track    Track
	reason   string
}

// decode_ws_event decodes a raw Lavalink v4 WebSocket JSON frame into a typed WsEvent.
pub fn (_ LavalinkV4Driver) decode_ws_event(raw string) !WsEvent {
	env := json2.decode[WsEnvelope](raw) or {
		return error('Failed to decode WebSocket frame envelope: ${err}')
	}
	match env.op {
		'ready' {
			return json2.decode[ReadyEvent](raw) or {
				return error('Failed to decode ready event: ${err}')
			}
		}
		'playerUpdate' {
			return json2.decode[PlayerUpdateEvent](raw) or {
				return error('Failed to decode playerUpdate event: ${err}')
			}
		}
		'stats' {
			return json2.decode[StatsEvent](raw) or {
				return error('Failed to decode stats event: ${err}')
			}
		}
		'event' {
			return decode_v4_player_event(env.event_type, raw)
		}
		else {
			return IgnoredEvent{
				op: env.op
			}
		}
	}
}

fn decode_v4_player_event(event_type string, raw string) !WsEvent {
	match event_type {
		'TrackStartEvent' {
			return json2.decode[TrackStartEvent](raw) or {
				return error('Failed to decode TrackStartEvent: ${err}')
			}
		}
		'TrackEndEvent' {
			raw_ev := json2.decode[RawTrackEndEvent](raw) or {
				return error('Failed to decode TrackEndEvent: ${err}')
			}
			return TrackEndEvent{
				guild_id:   raw_ev.guild_id
				track:      raw_ev.track
				reason:     parse_track_end_reason(raw_ev.reason)
				raw_reason: raw_ev.reason
			}
		}
		'TrackExceptionEvent' {
			return json2.decode[TrackExceptionEvent](raw) or {
				return error('Failed to decode TrackExceptionEvent: ${err}')
			}
		}
		'TrackStuckEvent' {
			return json2.decode[TrackStuckEvent](raw) or {
				return error('Failed to decode TrackStuckEvent: ${err}')
			}
		}
		'WebSocketClosedEvent' {
			return json2.decode[WebSocketClosedEvent](raw) or {
				return error('Failed to decode WebSocketClosedEvent: ${err}')
			}
		}
		else {
			return IgnoredEvent{
				op: 'event:${event_type}'
			}
		}
	}
}

fn rest_from_ctx(ctx DriverContext) RestClient {
	return new_rest_client_with_transport(ctx.config, ctx.transport)
}

// load_tracks resolves a URL or search query via GET /v4/loadtracks.
pub fn (_ LavalinkV4Driver) load_tracks(ctx DriverContext, identifier string) !LoadResult {
	return rest_from_ctx(ctx).load_tracks(identifier)
}

// decode_track decodes a single base64-encoded track via GET /v4/decodetrack.
pub fn (_ LavalinkV4Driver) decode_track(ctx DriverContext, encoded_track string) !Track {
	return rest_from_ctx(ctx).decode_track(encoded_track)
}

// decode_tracks decodes multiple base64-encoded tracks via POST /v4/decodetracks.
pub fn (_ LavalinkV4Driver) decode_tracks(ctx DriverContext, encoded_tracks []string) ![]Track {
	return rest_from_ctx(ctx).decode_tracks(encoded_tracks)
}

// get_players lists all active guild players for ctx.session_id.
pub fn (_ LavalinkV4Driver) get_players(ctx DriverContext) ![]Player {
	return rest_from_ctx(ctx).get_players(ctx.session_id)
}

// get_player fetches a single guild player for ctx.session_id.
pub fn (_ LavalinkV4Driver) get_player(ctx DriverContext, guild_id string) !Player {
	return rest_from_ctx(ctx).get_player(ctx.session_id, guild_id)
}

// update_player patches playback, volume, pause state, filters, or voice state via REST.
pub fn (mut _ LavalinkV4Driver) update_player(mut ctx DriverContext, guild_id string, params UpdatePlayerParams) !Player {
	return rest_from_ctx(ctx).update_player(ctx.session_id, guild_id, params)
}

// destroy_player destroys the guild player via DELETE /v4/sessions/{sessionId}/players/{guildId}.
pub fn (mut _ LavalinkV4Driver) destroy_player(mut ctx DriverContext, guild_id string) ! {
	rest_from_ctx(ctx).destroy_player(ctx.session_id, guild_id)!
}

// update_session configures session resuming via PATCH /v4/sessions/{sessionId}/session.
pub fn (mut _ LavalinkV4Driver) update_session(mut ctx DriverContext, params UpdateSessionParams) !Session {
	return rest_from_ctx(ctx).update_session(ctx.session_id, params)
}

// get_info returns server metadata from GET /v4/info.
pub fn (_ LavalinkV4Driver) get_info(ctx DriverContext) !Info {
	return rest_from_ctx(ctx).get_info()
}

// get_version returns the Lavalink server version string from GET /v4/version.
pub fn (_ LavalinkV4Driver) get_version(ctx DriverContext) !string {
	return rest_from_ctx(ctx).get_version()
}

// get_stats returns node statistics from GET /v4/stats.
pub fn (_ LavalinkV4Driver) get_stats(ctx DriverContext) !StatsEvent {
	return rest_from_ctx(ctx).get_stats()
}
