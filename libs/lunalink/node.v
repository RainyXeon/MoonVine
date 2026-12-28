module lunalink

import net.websocket
import sync
import time

// NodeEvents holds typed callback slices for events emitted by a Lavalink v4 Node.
pub struct NodeEvents {
pub mut:
	on_ready            []fn (ReadyEvent)
	on_player_update    []fn (PlayerUpdateEvent)
	on_stats            []fn (StatsEvent)
	on_track_start      []fn (TrackStartEvent)
	on_track_end        []fn (TrackEndEvent)
	on_track_exception  []fn (TrackExceptionEvent)
	on_track_stuck      []fn (TrackStuckEvent)
	on_websocket_closed []fn (WebSocketClosedEvent)
	on_disconnect       []fn (DisconnectEvent)
	on_closed           []fn (ClosedEvent)
	on_error            []fn (ErrorEvent)
	on_raw              []fn (string)
}

// Node manages a Lavalink/NodeLink WebSocket connection, Driver protocol adapter, session state, and event handlers.
@[heap]
pub struct Node {
pub:
	config NodeConfig
	rest   RestClient
pub mut:
	user_id      string
	driver       Driver        = new_lavalink_v4_driver()
	transport    RestTransport = DefaultRestTransport{}
	ws_open      ?WsOpenFn
	events       NodeEvents
	queue_events QueueEvents
mut:
	session_id         string
	resumed            bool
	connected          bool
	closed             bool
	auto_advance_queue bool
	stats              StatsEvent
	queues             map[string]&Queue
	player_data_map    map[string]&SafeMap[string, PlayerDataValue]
	client             &Client           = unsafe { nil }
	ws                 &websocket.Client = unsafe { nil }
	mutex              sync.RwMutex
}

// new_node constructs a Node using the default LavalinkV4Driver for the given Discord bot user_id.
pub fn new_node(config NodeConfig, user_id string) &Node {
	return new_node_with_driver(config, user_id, new_lavalink_v4_driver())
}

// new_node_with_driver constructs a Node backed by a custom Driver (e.g. Lavalink v3, NodeLink, or mock).
pub fn new_node_with_driver(config NodeConfig, user_id string, driver Driver) &Node {
	transport := DefaultRestTransport{}
	return &Node{
		config:     config
		user_id:    user_id
		rest:       new_rest_client_with_transport(config, transport)
		driver:     driver
		transport:  transport
		session_id: config.resume_session_id
	}
}

// set_driver replaces the active protocol Driver and returns n for chaining.
pub fn (mut n Node) set_driver(driver Driver) &Node {
	n.mutex.@lock()
	n.driver = driver
	n.mutex.unlock()
	return n
}

// driver_id returns the identifier reported by the active Driver.
pub fn (n &Node) driver_id() string {
	return n.driver.id()
}

// set_rest_transport replaces the HTTP transport used by the active Driver and returns n for chaining.
pub fn (mut n Node) set_rest_transport(transport RestTransport) &Node {
	n.mutex.@lock()
	n.transport = transport
	n.mutex.unlock()
	return n
}

// set_ws_open sets a custom WebSocket opener hook for proxies, dialers, or custom client options.
pub fn (mut n Node) set_ws_open(hook WsOpenFn) &Node {
	n.mutex.@lock()
	n.ws_open = hook
	n.mutex.unlock()
	return n
}

// set_user_id updates the Discord bot user ID used in WebSocket handshake headers and returns n for chaining.
pub fn (mut n Node) set_user_id(user_id string) &Node {
	n.mutex.@lock()
	n.user_id = user_id
	n.mutex.unlock()
	return n
}

// get_user_id returns the configured Discord bot user ID in a thread-safe manner.
pub fn (mut n Node) get_user_id() string {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.user_id
}

// set_session_id updates the stored session ID (useful for custom WS loops or session resuming).
pub fn (mut n Node) set_session_id(session_id string) {
	n.mutex.@lock()
	n.session_id = session_id
	n.mutex.unlock()
}

// driver_context builds a snapshot DriverContext containing current config, session, and transports.
pub fn (mut n Node) driver_context() DriverContext {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return DriverContext{
		config:     n.config
		user_id:    n.user_id
		session_id: n.session_id
		transport:  n.transport
		ws:         n.ws
	}
}

// queue returns the Queue for guild_id, creating and attaching it to this node if missing.
pub fn (mut n Node) queue(guild_id string) &Queue {
	n.mutex.@lock()
	defer {
		n.mutex.unlock()
	}
	if existing := n.queues[guild_id] {
		return existing
	}
	mut q := new_queue(guild_id)
	q.parent = n
	n.queues[guild_id] = q
	return q
}

// get_queue returns the existing Queue for guild_id, or none if none has been created yet.
pub fn (mut n Node) get_queue(guild_id string) ?&Queue {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.queues[guild_id] or { return none }
}

// remove_queue detaches and deletes the Queue for guild_id.
pub fn (mut n Node) remove_queue(guild_id string) {
	n.mutex.@lock()
	if mut existing := n.queues[guild_id] {
		existing.parent = unsafe { nil }
	}
	n.queues.delete(guild_id)
	n.mutex.unlock()
}

// clear_queues detaches and deletes all guild queues on this node.
pub fn (mut n Node) clear_queues() {
	n.mutex.@lock()
	for _, mut existing in n.queues {
		existing.parent = unsafe { nil }
	}
	n.queues = map[string]&Queue{}
	n.mutex.unlock()
}

// player_data returns the thread-safe custom data map for guild_id, creating it if missing.
pub fn (mut n Node) player_data(guild_id string) &SafeMap[string, PlayerDataValue] {
	n.mutex.@lock()
	defer {
		n.mutex.unlock()
	}
	if existing := n.player_data_map[guild_id] {
		return existing
	}
	mut store := &SafeMap[string, PlayerDataValue]{}
	n.player_data_map[guild_id] = store
	return store
}

// get_player_data returns the existing custom data map for guild_id, or none if none exists.
pub fn (mut n Node) get_player_data(guild_id string) ?&SafeMap[string, PlayerDataValue] {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.player_data_map[guild_id] or { return none }
}

// remove_player_data deletes the custom data map for guild_id.
pub fn (mut n Node) remove_player_data(guild_id string) {
	n.mutex.@lock()
	if mut existing := n.player_data_map[guild_id] {
		existing.clear()
	}
	n.player_data_map.delete(guild_id)
	n.mutex.unlock()
}

// clear_player_data clears and deletes all guild custom data maps on this node.
pub fn (mut n Node) clear_player_data() {
	n.mutex.@lock()
	for _, mut existing in n.player_data_map {
		existing.clear()
	}
	n.player_data_map = map[string]&SafeMap[string, PlayerDataValue]{}
	n.mutex.unlock()
}

// enable_queue_autoplay configures whether TrackEndEvent automatically advances and plays the next queued track.
pub fn (mut n Node) enable_queue_autoplay(enabled bool) &Node {
	n.mutex.@lock()
	n.auto_advance_queue = enabled
	n.mutex.unlock()
	return n
}

fn (mut n Node) is_queue_autoplay() bool {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.auto_advance_queue
}

// on_queue_add registers a node-level handler invoked when tracks are added to any guild queue.
pub fn (mut n Node) on_queue_add(handler fn (QueueAddEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_add << handler
	n.mutex.unlock()
	return n
}

// on_queue_remove registers a node-level handler invoked when a track is removed from any guild queue.
pub fn (mut n Node) on_queue_remove(handler fn (QueueRemoveEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_remove << handler
	n.mutex.unlock()
	return n
}

// on_queue_clear registers a node-level handler invoked when any guild queue is cleared.
pub fn (mut n Node) on_queue_clear(handler fn (QueueClearEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_clear << handler
	n.mutex.unlock()
	return n
}

// on_queue_shuffle registers a node-level handler invoked when any guild queue is shuffled.
pub fn (mut n Node) on_queue_shuffle(handler fn (QueueShuffleEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_shuffle << handler
	n.mutex.unlock()
	return n
}

// on_queue_loop registers a node-level handler invoked when any guild queue loop mode changes.
pub fn (mut n Node) on_queue_loop(handler fn (QueueLoopEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_loop << handler
	n.mutex.unlock()
	return n
}

// on_queue_empty registers a node-level handler invoked when any guild queue runs out of tracks.
pub fn (mut n Node) on_queue_empty(handler fn (QueueEmptyEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_empty << handler
	n.mutex.unlock()
	return n
}

// on_queue_next registers a node-level handler invoked when any guild queue advances to a track.
pub fn (mut n Node) on_queue_next(handler fn (QueueNextEvent)) &Node {
	n.mutex.@lock()
	n.queue_events.on_next << handler
	n.mutex.unlock()
	return n
}

fn (mut n Node) get_client() &Client {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.client
}

fn (mut n Node) emit_queue_add(ev QueueAddEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_add.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_add(mut n, ev)
	}
}

fn (mut n Node) emit_queue_remove(ev QueueRemoveEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_remove.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_remove(mut n, ev)
	}
}

fn (mut n Node) emit_queue_clear(ev QueueClearEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_clear.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_clear(mut n, ev)
	}
}

fn (mut n Node) emit_queue_shuffle(ev QueueShuffleEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_shuffle.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_shuffle(mut n, ev)
	}
}

fn (mut n Node) emit_queue_loop(ev QueueLoopEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_loop.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_loop(mut n, ev)
	}
}

fn (mut n Node) emit_queue_empty(ev QueueEmptyEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_empty.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_empty(mut n, ev)
	}
}

fn (mut n Node) emit_queue_next(ev QueueNextEvent) {
	n.mutex.rlock()
	handlers := n.queue_events.on_next.clone()
	mut client := n.client
	n.mutex.runlock()
	for handler in handlers {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_queue_next(mut n, ev)
	}
}

// dispatch_raw feeds a raw WebSocket text frame through the active Driver and dispatches typed events.
pub fn (mut n Node) dispatch_raw(raw string) {
	n.handle_frame(raw)
}

// on_ready registers a handler invoked when Lavalink sends the ready op.
pub fn (mut n Node) on_ready(handler fn (ReadyEvent)) &Node {
	n.events.on_ready << handler
	return n
}

// on_player_update registers a handler invoked on periodic playerUpdate frames.
pub fn (mut n Node) on_player_update(handler fn (PlayerUpdateEvent)) &Node {
	n.events.on_player_update << handler
	return n
}

// on_stats registers a handler invoked when Lavalink reports node statistics.
pub fn (mut n Node) on_stats(handler fn (StatsEvent)) &Node {
	n.events.on_stats << handler
	return n
}

// on_track_start registers a handler invoked when a track starts playing.
pub fn (mut n Node) on_track_start(handler fn (TrackStartEvent)) &Node {
	n.events.on_track_start << handler
	return n
}

// on_track_end registers a handler invoked when a track ends.
pub fn (mut n Node) on_track_end(handler fn (TrackEndEvent)) &Node {
	n.events.on_track_end << handler
	return n
}

// on_track_exception registers a handler invoked when track playback throws an exception.
pub fn (mut n Node) on_track_exception(handler fn (TrackExceptionEvent)) &Node {
	n.events.on_track_exception << handler
	return n
}

// on_track_stuck registers a handler invoked when a track becomes stuck.
pub fn (mut n Node) on_track_stuck(handler fn (TrackStuckEvent)) &Node {
	n.events.on_track_stuck << handler
	return n
}

// on_websocket_closed registers a handler invoked when Discord closes a guild voice WebSocket.
pub fn (mut n Node) on_websocket_closed(handler fn (WebSocketClosedEvent)) &Node {
	n.events.on_websocket_closed << handler
	return n
}

// on_disconnect registers a handler invoked when the Lavalink WebSocket disconnects.
pub fn (mut n Node) on_disconnect(handler fn (DisconnectEvent)) &Node {
	n.events.on_disconnect << handler
	return n
}

// on_closed registers a handler invoked when the node gives up reconnecting after exhausting max_reconnect_attempts.
pub fn (mut n Node) on_closed(handler fn (ClosedEvent)) &Node {
	n.events.on_closed << handler
	return n
}

// on_error registers a handler invoked on WebSocket, decode, or reconnect errors.
pub fn (mut n Node) on_error(handler fn (ErrorEvent)) &Node {
	n.events.on_error << handler
	return n
}

// on_raw registers a handler invoked with every raw text frame received from Lavalink.
pub fn (mut n Node) on_raw(handler fn (string)) &Node {
	n.events.on_raw << handler
	return n
}

// is_connected reports whether the node WebSocket is currently connected.
pub fn (mut n Node) is_connected() bool {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.connected
}

// get_session_id returns the active Lavalink session ID, if initialized.
pub fn (mut n Node) get_session_id() string {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.session_id
}

// get_stats returns the latest statistics received from the node.
pub fn (mut n Node) get_stats() StatsEvent {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.stats
}

// is_resumed reports whether the current session was resumed on reconnect.
pub fn (mut n Node) is_resumed() bool {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.resumed
}

// connect opens the WebSocket connection to Lavalink and listens on a background thread.
pub fn (mut n Node) connect() ! {
	if n.get_user_id() == '' {
		return error('USER_ID_REQUIRED')
	}
	n.mutex.@lock()
	n.closed = false
	n.mutex.unlock()

	mut ws := n.open_websocket()!
	spawn n.run_loop(mut ws)
}

// connect_blocking opens the WebSocket connection to Lavalink and blocks while listening.
pub fn (mut n Node) connect_blocking() ! {
	if n.get_user_id() == '' {
		return error('USER_ID_REQUIRED')
	}
	n.mutex.@lock()
	n.closed = false
	n.mutex.unlock()

	mut ws := n.open_websocket()!
	n.run_loop(mut ws)
}

// close disables reconnection and closes the active Lavalink WebSocket.
pub fn (mut n Node) close() ! {
	n.mutex.@lock()
	n.closed = true
	n.connected = false
	mut ws := n.ws
	n.mutex.unlock()
	if !isnil(ws) {
		ws.close(1000, 'Client closed')!
	}
}

fn (mut n Node) is_closed() bool {
	n.mutex.rlock()
	defer {
		n.mutex.runlock()
	}
	return n.closed
}

fn (mut n Node) open_websocket() !&websocket.Client {
	ctx := n.driver_context()
	url := n.driver.ws_url(n.config)
	headers := n.driver.ws_headers(ctx)

	mut ws := &websocket.Client(unsafe { nil })
	if open_fn := n.ws_open {
		ws = open_fn(url, headers)!
	} else {
		ws = websocket.new_client(url, websocket.ClientOpt{
			read_timeout: time.infinite
		})!
		ws.logger.set_level(.disabled)
		for key, value in headers {
			if key.to_lower() == 'authorization' {
				ws.header.add(.authorization, value)
			} else {
				ws.header.add_custom(key, value)!
			}
		}
	}
	ws.on_message_ref(node_on_message, voidptr(n))
	ws.on_close_ref(node_on_close, voidptr(n))
	ws.on_error_ref(node_on_error, voidptr(n))
	ws.connect()!

	n.mutex.@lock()
	n.ws = ws
	n.connected = true
	n.mutex.unlock()
	return ws
}

fn (mut n Node) run_loop(mut initial_ws websocket.Client) {
	mut ws := initial_ws
	mut attempts := 0
	for {
		ws.listen() or {
			n.emit_error('WebSocket listen error: ${err}')
		}
		n.mutex.@lock()
		n.connected = false
		n.mutex.unlock()

		if n.is_closed() {
			break
		}
		max_attempts := n.config.max_reconnect_attempts
		if max_attempts > 0 && attempts >= max_attempts {
			n.handle_reconnect_exhausted(max_attempts)
			break
		}
		attempts++
		delay := if n.config.reconnect_delay_ms > 0 {
			n.config.reconnect_delay_ms
		} else {
			default_reconnect_delay_ms
		}
		time.sleep(delay * time.millisecond)
		if n.is_closed() {
			break
		}
		ws = n.open_websocket() or {
			n.emit_error('Reconnect attempt ${attempts} failed: ${err}')
			continue
		}
		attempts = 0
	}
}

fn (mut n Node) handle_reconnect_exhausted(attempts int) {
	reason := 'Reached max reconnect attempts (${attempts})'
	n.emit_error(reason)

	n.mutex.@lock()
	n.closed = true
	n.connected = false
	mut client := n.client
	n.mutex.unlock()

	n.clear_queues()
	n.clear_player_data()
	if !isnil(client) {
		client.remove_node(n.config.name)
	}

	ev := ClosedEvent{
		reason:   reason
		attempts: attempts
	}
	for handler in n.events.on_closed {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_closed(mut n, ev)
	}
}

fn node_on_message(mut _ws websocket.Client, msg &websocket.Message, ref voidptr) ! {
	if msg.opcode != .text_frame {
		return
	}
	mut n := unsafe { &Node(ref) }
	n.handle_frame(msg.payload.bytestr())
}

fn node_on_close(mut _ws websocket.Client, code int, reason string, ref voidptr) ! {
	mut n := unsafe { &Node(ref) }
	n.mutex.@lock()
	n.connected = false
	mut client := n.client
	n.mutex.unlock()
	ev := DisconnectEvent{
		code:   code
		reason: reason
	}
	for handler in n.events.on_disconnect {
		handler(ev)
	}
	if !isnil(client) {
		client.emit_disconnect(mut n, ev)
	}
}

fn node_on_error(mut _ws websocket.Client, err string, ref voidptr) ! {
	mut n := unsafe { &Node(ref) }
	n.emit_error(err)
}

fn (mut n Node) handle_frame(raw string) {
	for handler in n.events.on_raw {
		handler(raw)
	}
	mut client := n.get_client()
	if !isnil(client) {
		client.emit_raw(mut n, raw)
	}
	ev := n.driver.decode_ws_event(raw) or {
		n.emit_error('${err}')
		return
	}
	match ev {
		ReadyEvent {
			n.mutex.@lock()
			n.session_id = ev.session_id
			n.resumed = ev.resumed
			n.mutex.unlock()
			for handler in n.events.on_ready {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_ready(mut n, ev)
			}
		}
		PlayerUpdateEvent {
			for handler in n.events.on_player_update {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_player_update(mut n, ev)
			}
		}
		StatsEvent {
			n.mutex.@lock()
			n.stats = ev
			n.mutex.unlock()
			for handler in n.events.on_stats {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_stats(mut n, ev)
			}
		}
		TrackStartEvent {
			for handler in n.events.on_track_start {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_track_start(mut n, ev)
			}
		}
		TrackEndEvent {
			for handler in n.events.on_track_end {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_track_end(mut n, ev)
			}
			if n.is_queue_autoplay() && ev.reason.may_start_next() {
				if mut q := n.get_queue(ev.guild_id) {
					if next_qt := q.next() {
						n.play(ev.guild_id, next_qt.track.encoded, PlayOptions{}) or {
							n.emit_error('Queue autoplay failed for guild ${ev.guild_id}: ${err}')
						}
					}
				}
			}
		}
		TrackExceptionEvent {
			for handler in n.events.on_track_exception {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_track_exception(mut n, ev)
			}
		}
		TrackStuckEvent {
			for handler in n.events.on_track_stuck {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_track_stuck(mut n, ev)
			}
		}
		WebSocketClosedEvent {
			for handler in n.events.on_websocket_closed {
				handler(ev)
			}
			if !isnil(client) {
				client.emit_websocket_closed(mut n, ev)
			}
		}
		IgnoredEvent {}
	}
}

fn (mut n Node) emit_error(message string) {
	ev := ErrorEvent{
		message: message
	}
	for handler in n.events.on_error {
		handler(ev)
	}
	mut client := n.get_client()
	if !isnil(client) {
		client.emit_error(mut n, ev)
	}
}

// load_tracks resolves a URL or search query via the active Driver.
pub fn (mut n Node) load_tracks(identifier string) !LoadResult {
	return n.driver.load_tracks(n.driver_context(), identifier)
}

// decode_track decodes a single base64-encoded track via the active Driver.
pub fn (mut n Node) decode_track(encoded_track string) !Track {
	return n.driver.decode_track(n.driver_context(), encoded_track)
}

// decode_tracks decodes multiple base64-encoded tracks via the active Driver.
pub fn (mut n Node) decode_tracks(encoded_tracks []string) ![]Track {
	return n.driver.decode_tracks(n.driver_context(), encoded_tracks)
}

// get_info fetches server metadata via the active Driver.
pub fn (mut n Node) get_info() !Info {
	return n.driver.get_info(n.driver_context())
}

// get_version fetches the server version string via the active Driver.
pub fn (mut n Node) get_version() !string {
	return n.driver.get_version(n.driver_context())
}

// fetch_stats fetches live node statistics via the active Driver REST method.
pub fn (mut n Node) fetch_stats() !StatsEvent {
	return n.driver.get_stats(n.driver_context())
}

// configure_resuming enables or disables session resuming with the given timeout in seconds.
pub fn (mut n Node) configure_resuming(resuming bool, timeout_seconds int) !Session {
	mut ctx := n.require_context()!
	return n.driver.update_session(mut ctx, UpdateSessionParams{
		resuming: resuming
		timeout:  timeout_seconds
	})
}

// get_players lists all active guild players on the node for the current session.
pub fn (mut n Node) get_players() ![]Player {
	ctx := n.require_context()!
	return n.driver.get_players(ctx)
}

// get_player fetches the player state for guild_id.
pub fn (mut n Node) get_player(guild_id string) !Player {
	ctx := n.require_context()!
	return n.driver.get_player(ctx, guild_id)
}

// update_player sends a raw UpdatePlayerParams patch for guild_id via the active Driver.
pub fn (mut n Node) update_player(guild_id string, params UpdatePlayerParams) !Player {
	mut ctx := n.require_context()!
	return n.driver.update_player(mut ctx, guild_id, params)
}

// destroy_player destroys the guild player and disconnects from voice via the active Driver.
pub fn (mut n Node) destroy_player(guild_id string) ! {
	mut ctx := n.require_context()!
	n.driver.destroy_player(mut ctx, guild_id)!
}

fn (mut n Node) require_context() !DriverContext {
	ctx := n.driver_context()
	if ctx.session_id == '' {
		return error('LAVALINK_SESSION_NOT_READY')
	}
	return ctx
}

// play starts playing an encoded track string on guild_id.
pub fn (mut n Node) play(guild_id string, encoded_track string, opts PlayOptions) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		track:      UpdateTrackParams{
			encoded: encoded_track
		}
		position:   opts.position
		end_time:   opts.end_time
		volume:     opts.volume
		paused:     opts.paused
		no_replace: opts.no_replace
	})
}

// play_identifier instructs Lavalink to play a track identifier or URL directly on guild_id.
pub fn (mut n Node) play_identifier(guild_id string, identifier string, opts PlayOptions) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		track:      UpdateTrackParams{
			identifier: identifier
		}
		position:   opts.position
		end_time:   opts.end_time
		volume:     opts.volume
		paused:     opts.paused
		no_replace: opts.no_replace
	})
}

// stop halts playback on guild_id by sending track.encoded = null.
pub fn (mut n Node) stop(guild_id string) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		track: UpdateTrackParams{
			stop: true
		}
	})
}

// pause pauses or resumes playback on guild_id.
pub fn (mut n Node) pause(guild_id string, paused bool) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		paused: paused
	})
}

// set_volume sets the player volume percentage (0-1000) on guild_id.
pub fn (mut n Node) set_volume(guild_id string, volume int) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		volume: volume
	})
}

// seek jumps playback on guild_id to position_ms milliseconds.
pub fn (mut n Node) seek(guild_id string, position_ms i64) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		position: position_ms
	})
}

// set_filters replaces the active audio filters on guild_id.
pub fn (mut n Node) set_filters(guild_id string, filters Filters) !Player {
	return n.update_player(guild_id, UpdatePlayerParams{
		filters: filters
	})
}

// update_voice forwards Discord voice credentials to Lavalink for guild_id.
pub fn (mut n Node) update_voice(guild_id string, voice VoiceState) !Player {
	if !voice.ready() {
		return error('VOICE_STATE_INCOMPLETE')
	}
	return n.update_player(guild_id, UpdatePlayerParams{
		voice: voice
	})
}
