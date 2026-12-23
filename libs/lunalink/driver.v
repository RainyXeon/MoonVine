module lunalink

import net.http
import net.websocket

// IgnoredEvent represents a valid WebSocket frame that does not map to a typed Node event.
pub struct IgnoredEvent {
pub:
	op string
}

// WsEvent is the unified event sum type returned by Driver.decode_ws_event.
pub type WsEvent = ReadyEvent
	| PlayerUpdateEvent
	| StatsEvent
	| TrackStartEvent
	| TrackEndEvent
	| TrackExceptionEvent
	| TrackStuckEvent
	| WebSocketClosedEvent
	| IgnoredEvent

// HttpRequest describes an outgoing HTTP request executed by a RestTransport.
pub struct HttpRequest {
pub:
	method  http.Method
	url     string
	headers map[string]string
	body    string
}

// RestTransport executes HTTP requests on behalf of drivers and RestClient.
// Implement this interface to plug in a custom HTTP client, proxy, logger, or test mock.
pub interface RestTransport {
mut:
	do_request(req HttpRequest) !http.Response
}

// DefaultRestTransport executes HTTP requests using V's standard net.http.fetch.
pub struct DefaultRestTransport {}

// do_request sends req via net.http.fetch and returns the raw HTTP response.
pub fn (mut _ DefaultRestTransport) do_request(req HttpRequest) !http.Response {
	mut header := http.new_header()
	for key, value in req.headers {
		header.add_custom(key, value)!
	}
	return http.fetch(http.FetchConfig{
		method: req.method
		url:    req.url
		header: header
		data:   req.body
	})
}

// DriverContext provides node configuration, session state, and HTTP/WS transport helpers to Driver methods.
pub struct DriverContext {
pub:
	config     NodeConfig
	user_id    string
	session_id string
pub mut:
	transport RestTransport     = DefaultRestTransport{}
	ws        &websocket.Client = unsafe { nil }
}

// request sends an authenticated HTTP request using ctx.transport and validates 2xx status codes.
pub fn (mut ctx DriverContext) request(method http.Method, path string, body string, extra_headers map[string]string) !http.Response {
	mut headers := map[string]string{}
	headers['Authorization'] = ctx.config.password
	if body.len > 0 {
		headers['Content-Type'] = 'application/json'
	}
	for key, value in extra_headers {
		headers[key] = value
	}
	res := ctx.transport.do_request(HttpRequest{
		method:  method
		url:     '${ctx.config.rest_url()}${path}'
		headers: headers
		body:    body
	})!
	if res.status_code >= 200 && res.status_code < 300 {
		return res
	}
	return error('Lavalink HTTP Error [${res.status_code}] ${method} ${path}: ${res.body}')
}

// send_ws transmits a raw JSON text frame over the active node WebSocket (useful for WS-based drivers like Lavalink v3).
pub fn (mut ctx DriverContext) send_ws(payload string) ! {
	if isnil(ctx.ws) {
		return error('WEBSOCKET_NOT_CONNECTED')
	}
	ctx.ws.write_string(payload)!
}

// WsOpenFn allows overriding how Node opens and configures a WebSocket client.
pub type WsOpenFn = fn (url string, headers map[string]string) !&websocket.Client

// Driver abstracts protocol differences between Lavalink v4, Lavalink v3, NodeLink, or custom audio servers.
// Implement this interface to add support for a custom WebSocket and/or REST protocol.
pub interface Driver {
	id() string
	ws_url(config NodeConfig) string
	ws_headers(ctx DriverContext) map[string]string
	decode_ws_event(raw string) !WsEvent
	load_tracks(ctx DriverContext, identifier string) !LoadResult
	decode_track(ctx DriverContext, encoded_track string) !Track
	decode_tracks(ctx DriverContext, encoded_tracks []string) ![]Track
	get_players(ctx DriverContext) ![]Player
	get_player(ctx DriverContext, guild_id string) !Player
	get_info(ctx DriverContext) !Info
	get_version(ctx DriverContext) !string
	get_stats(ctx DriverContext) !StatsEvent
mut:
	update_player(mut ctx DriverContext, guild_id string, params UpdatePlayerParams) !Player
	destroy_player(mut ctx DriverContext, guild_id string) !
	update_session(mut ctx DriverContext, params UpdateSessionParams) !Session
}
