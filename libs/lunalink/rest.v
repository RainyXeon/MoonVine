module lunalink

import json2
import net.http
import net.urllib

// RestClient sends authenticated requests to a Lavalink v4 REST API server.
pub struct RestClient {
pub:
	config    NodeConfig
	transport RestTransport = DefaultRestTransport{}
}

// new_rest_client constructs a RestClient for the given Lavalink node configuration.
pub fn new_rest_client(config NodeConfig) RestClient {
	return RestClient{
		config:    config
		transport: DefaultRestTransport{}
	}
}

// new_rest_client_with_transport constructs a RestClient using a custom RestTransport.
pub fn new_rest_client_with_transport(config NodeConfig, transport RestTransport) RestClient {
	return RestClient{
		config:    config
		transport: transport
	}
}

fn (r RestClient) request(method http.Method, path string, body string) !http.Response {
	mut ctx := DriverContext{
		config:    r.config
		transport: r.transport
	}
	return ctx.request(method, path, body, map[string]string{})
}

struct RawLoadResult {
	load_type string    @[json: 'loadType']
	data      json2.Any
}

struct RawPlaylistData {
	info   PlaylistInfo
	tracks []Track
}

// load_tracks resolves a URL or search query (e.g. "ytsearch:never gonna give you up").
pub fn (r RestClient) load_tracks(identifier string) !LoadResult {
	encoded := urllib.query_escape(identifier)
	res := r.request(.get, '/v4/loadtracks?identifier=${encoded}', '')!
	return parse_load_result(res.body)
}

// parse_load_result decodes a raw Lavalink v4 /v4/loadtracks JSON response body.
pub fn parse_load_result(body string) !LoadResult {
	raw := json2.decode[RawLoadResult](body) or {
		return error('Failed to decode loadtracks response: ${err}')
	}
	data_str := raw.data.str()
	match raw.load_type {
		'track' {
			track := json2.decode[Track](data_str) or {
				return error('Failed to decode loaded track: ${err}')
			}
			return LoadResult{
				load_type: .track
				tracks:    [track]
			}
		}
		'playlist' {
			playlist := json2.decode[RawPlaylistData](data_str) or {
				return error('Failed to decode loaded playlist: ${err}')
			}
			return LoadResult{
				load_type:     .playlist
				tracks:        playlist.tracks
				playlist_info: playlist.info
			}
		}
		'search' {
			tracks := json2.decode[[]Track](data_str) or {
				return error('Failed to decode search results: ${err}')
			}
			return LoadResult{
				load_type: .search
				tracks:    tracks
			}
		}
		'empty' {
			return LoadResult{
				load_type: .empty
			}
		}
		'error' {
			exc := json2.decode[LoadException](data_str) or {
				LoadException{
					message:  data_str
					severity: 'common'
					cause:    'decode_error'
				}
			}
			return LoadResult{
				load_type: .error
				exception: exc
			}
		}
		else {
			return error('Unknown Lavalink loadType: ${raw.load_type}')
		}
	}
}

// decode_track decodes a single base64-encoded Lavalink track string.
pub fn (r RestClient) decode_track(encoded_track string) !Track {
	encoded := urllib.query_escape(encoded_track)
	res := r.request(.get, '/v4/decodetrack?encodedTrack=${encoded}', '')!
	return json2.decode[Track](res.body) or {
		return error('Failed to decode track response: ${err}')
	}
}

// decode_tracks decodes multiple base64-encoded Lavalink track strings in one request.
pub fn (r RestClient) decode_tracks(encoded_tracks []string) ![]Track {
	res := r.request(.post, '/v4/decodetracks', json2.encode(encoded_tracks))!
	return json2.decode[[]Track](res.body) or {
		return error('Failed to decode tracks response: ${err}')
	}
}

// get_players returns all active players belonging to session_id.
pub fn (r RestClient) get_players(session_id string) ![]Player {
	res := r.request(.get, '/v4/sessions/${session_id}/players', '')!
	return json2.decode[[]Player](res.body) or {
		return error('Failed to decode players response: ${err}')
	}
}

// get_player returns the current player state for guild_id under session_id.
pub fn (r RestClient) get_player(session_id string, guild_id string) !Player {
	res := r.request(.get, '/v4/sessions/${session_id}/players/${guild_id}', '')!
	return json2.decode[Player](res.body) or {
		return error('Failed to decode player response: ${err}')
	}
}

// update_player updates playback, volume, pause state, filters, or voice state for guild_id.
pub fn (r RestClient) update_player(session_id string, guild_id string, params UpdatePlayerParams) !Player {
	query := if params.no_replace { '?noReplace=true' } else { '' }
	body := encode_update_player_payload(params)
	res := r.request(.patch, '/v4/sessions/${session_id}/players/${guild_id}${query}', body)!
	return json2.decode[Player](res.body) or {
		return error('Failed to decode updated player response: ${err}')
	}
}

// destroy_player destroys the player for guild_id and disconnects it from voice.
pub fn (r RestClient) destroy_player(session_id string, guild_id string) ! {
	r.request(.delete, '/v4/sessions/${session_id}/players/${guild_id}', '')!
}

// update_session configures session resuming behavior for session_id.
pub fn (r RestClient) update_session(session_id string, params UpdateSessionParams) !Session {
	mut payload := map[string]json2.Any{}
	if resuming := params.resuming {
		payload['resuming'] = json2.Any(resuming)
	}
	if timeout := params.timeout {
		payload['timeout'] = json2.Any(timeout)
	}
	res := r.request(.patch, '/v4/sessions/${session_id}/session', payload.str())!
	return json2.decode[Session](res.body) or {
		return error('Failed to decode session response: ${err}')
	}
}

// get_info returns Lavalink server version, JVM, plugins, and enabled sources.
pub fn (r RestClient) get_info() !Info {
	res := r.request(.get, '/v4/info', '')!
	return json2.decode[Info](res.body) or {
		return error('Failed to decode info response: ${err}')
	}
}

// get_version returns the Lavalink server version string from GET /v4/version.
pub fn (r RestClient) get_version() !string {
	res := r.request(.get, '/v4/version', '')!
	return res.body.trim_space()
}

// get_stats returns node statistics from GET /v4/stats.
pub fn (r RestClient) get_stats() !StatsEvent {
	res := r.request(.get, '/v4/stats', '')!
	return json2.decode[StatsEvent](res.body) or {
		return error('Failed to decode stats response: ${err}')
	}
}

// encode_update_player_payload serializes UpdatePlayerParams to Lavalink v4 JSON, emitting null for stop.
pub fn encode_update_player_payload(params UpdatePlayerParams) string {
	mut payload := map[string]json2.Any{}
	if track := params.track {
		mut t := map[string]json2.Any{}
		if track.stop {
			t['encoded'] = json2.null
		} else if encoded := track.encoded {
			t['encoded'] = json2.Any(encoded)
		} else if identifier := track.identifier {
			t['identifier'] = json2.Any(identifier)
		}
		payload['track'] = json2.Any(t)
	}
	if position := params.position {
		payload['position'] = json2.Any(position)
	}
	if end_time := params.end_time {
		payload['endTime'] = json2.Any(end_time)
	}
	if volume := params.volume {
		payload['volume'] = json2.Any(volume)
	}
	if paused := params.paused {
		payload['paused'] = json2.Any(paused)
	}
	if voice := params.voice {
		mut v := map[string]json2.Any{}
		v['token'] = json2.Any(voice.token)
		v['endpoint'] = json2.Any(voice.endpoint)
		v['sessionId'] = json2.Any(voice.session_id)
		if channel_id := voice.channel_id {
			v['channelId'] = json2.Any(channel_id)
		}
		payload['voice'] = json2.Any(v)
	}
	if filters := params.filters {
		encoded := json2.encode(filters)
		if any_filters := json2.decode[json2.Any](encoded) {
			payload['filters'] = any_filters
		}
	}
	return payload.str()
}
