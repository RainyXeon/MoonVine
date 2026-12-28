module lunalink

import sync

// ClientEventKind identifies an event channel managed by Client.
pub enum ClientEventKind {
	ready
	stats
	disconnect
	closed
	error
	raw
	player_update
	track_start
	track_end
	track_exception
	track_stuck
	websocket_closed
	queue_add
	queue_remove
	queue_clear
	queue_shuffle
	queue_loop
	queue_empty
	queue_next
}

// ClientReadyEvent wraps a ReadyEvent together with the Node that emitted it.
pub struct ClientReadyEvent {
pub mut:
	node &Node
pub:
	event ReadyEvent
}

// ClientStatsEvent wraps a StatsEvent together with the Node that emitted it.
pub struct ClientStatsEvent {
pub mut:
	node &Node
pub:
	event StatsEvent
}

// ClientDisconnectEvent wraps a DisconnectEvent together with the Node that emitted it.
pub struct ClientDisconnectEvent {
pub mut:
	node &Node
pub:
	event DisconnectEvent
}

// ClientClosedEvent wraps a ClosedEvent together with the Node that was closed.
pub struct ClientClosedEvent {
pub mut:
	node &Node
pub:
	event ClosedEvent
}

// ClientErrorEvent wraps an ErrorEvent together with the Node that emitted it.
pub struct ClientErrorEvent {
pub mut:
	node &Node
pub:
	event ErrorEvent
}

// ClientRawEvent wraps a raw WebSocket frame together with the Node that received it.
pub struct ClientRawEvent {
pub mut:
	node &Node
pub:
	raw string
}

// ClientPlayerUpdateEvent wraps a PlayerUpdateEvent with its Node and PlayerHandle.
pub struct ClientPlayerUpdateEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event PlayerUpdateEvent
}

// ClientTrackStartEvent wraps a TrackStartEvent with its Node and PlayerHandle.
pub struct ClientTrackStartEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event TrackStartEvent
}

// ClientTrackEndEvent wraps a TrackEndEvent with its Node and PlayerHandle.
pub struct ClientTrackEndEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event TrackEndEvent
}

// ClientTrackExceptionEvent wraps a TrackExceptionEvent with its Node and PlayerHandle.
pub struct ClientTrackExceptionEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event TrackExceptionEvent
}

// ClientTrackStuckEvent wraps a TrackStuckEvent with its Node and PlayerHandle.
pub struct ClientTrackStuckEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event TrackStuckEvent
}

// ClientWebSocketClosedEvent wraps a WebSocketClosedEvent with its Node and PlayerHandle.
pub struct ClientWebSocketClosedEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event WebSocketClosedEvent
}

// ClientQueueAddEvent wraps a QueueAddEvent with its Node and PlayerHandle.
pub struct ClientQueueAddEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueAddEvent
}

// ClientQueueRemoveEvent wraps a QueueRemoveEvent with its Node and PlayerHandle.
pub struct ClientQueueRemoveEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueRemoveEvent
}

// ClientQueueClearEvent wraps a QueueClearEvent with its Node and PlayerHandle.
pub struct ClientQueueClearEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueClearEvent
}

// ClientQueueShuffleEvent wraps a QueueShuffleEvent with its Node and PlayerHandle.
pub struct ClientQueueShuffleEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueShuffleEvent
}

// ClientQueueLoopEvent wraps a QueueLoopEvent with its Node and PlayerHandle.
pub struct ClientQueueLoopEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueLoopEvent
}

// ClientQueueEmptyEvent wraps a QueueEmptyEvent with its Node and PlayerHandle.
pub struct ClientQueueEmptyEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueEmptyEvent
}

// ClientQueueNextEvent wraps a QueueNextEvent with its Node and PlayerHandle.
pub struct ClientQueueNextEvent {
pub mut:
	node   &Node
	player PlayerHandle
pub:
	event QueueNextEvent
}

struct ListenerEntry[T] {
	id      u64
	handler fn (T) @[required]
}

fn remove_listener_by_id[T](mut entries []ListenerEntry[T], id u64) bool {
	for i, entry in entries {
		if entry.id == id {
			entries.delete(i)
			if entries.len == 0 {
				entries = []ListenerEntry[T]{}
			}
			return true
		}
	}
	return false
}

fn clone_handlers[T](entries []ListenerEntry[T]) []fn (T) {
	mut out := []fn (T){cap: entries.len}
	for entry in entries {
		out << entry.handler
	}
	return out
}

// ClientOptions configures optional initial settings for new_client.
@[params]
pub struct ClientOptions {
pub:
	user_id string
}

// Client centralizes node tracking, guild player tracking, voice credentials, and droppable event listeners.
@[heap]
pub struct Client {
pub mut:
	user_id string
mut:
	nodes_map          map[string]&Node
	player_nodes       map[string]string
	voices             map[string]VoiceState
	auto_advance_queue bool
	next_listener_id   u64 = 1
	mutex              sync.RwMutex

	ready_listeners            []ListenerEntry[ClientReadyEvent]
	stats_listeners            []ListenerEntry[ClientStatsEvent]
	disconnect_listeners       []ListenerEntry[ClientDisconnectEvent]
	closed_listeners           []ListenerEntry[ClientClosedEvent]
	error_listeners            []ListenerEntry[ClientErrorEvent]
	raw_listeners              []ListenerEntry[ClientRawEvent]
	player_update_listeners    []ListenerEntry[ClientPlayerUpdateEvent]
	track_start_listeners      []ListenerEntry[ClientTrackStartEvent]
	track_end_listeners        []ListenerEntry[ClientTrackEndEvent]
	track_exception_listeners  []ListenerEntry[ClientTrackExceptionEvent]
	track_stuck_listeners      []ListenerEntry[ClientTrackStuckEvent]
	websocket_closed_listeners []ListenerEntry[ClientWebSocketClosedEvent]
	queue_add_listeners        []ListenerEntry[ClientQueueAddEvent]
	queue_remove_listeners     []ListenerEntry[ClientQueueRemoveEvent]
	queue_clear_listeners      []ListenerEntry[ClientQueueClearEvent]
	queue_shuffle_listeners    []ListenerEntry[ClientQueueShuffleEvent]
	queue_loop_listeners       []ListenerEntry[ClientQueueLoopEvent]
	queue_empty_listeners      []ListenerEntry[ClientQueueEmptyEvent]
	queue_next_listeners       []ListenerEntry[ClientQueueNextEvent]
}

// new_client constructs a centralized Client; user_id is optional initially and can be set later via set_user_id.
pub fn new_client(opts ClientOptions) &Client {
	return &Client{
		user_id: opts.user_id
	}
}

// set_user_id sets the Discord bot user ID on c and propagates it to all currently attached nodes.
pub fn (mut c Client) set_user_id(user_id string) &Client {
	c.mutex.@lock()
	c.user_id = user_id
	c.mutex.unlock()
	for mut node in c.nodes() {
		node.set_user_id(user_id)
	}
	return c
}

// get_user_id returns the configured Discord bot user ID in a thread-safe manner.
pub fn (mut c Client) get_user_id() string {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.user_id
}

fn (mut c Client) alloc_listener_id() u64 {
	id := c.next_listener_id
	c.next_listener_id++
	return id
}

// add_node creates, registers, and attaches a Lavalink v4 Node to c.
pub fn (mut c Client) add_node(config NodeConfig) &Node {
	mut node := new_node(config, c.get_user_id())
	return c.attach_node(mut node)
}

// add_node_with_driver creates, registers, and attaches a Node using a custom Driver.
pub fn (mut c Client) add_node_with_driver(config NodeConfig, driver Driver) &Node {
	mut node := new_node_with_driver(config, c.get_user_id(), driver)
	return c.attach_node(mut node)
}

// attach_node registers an existing Node with c and forwards its node, player, and queue events.
pub fn (mut c Client) attach_node(mut node Node) &Node {
	c.mutex.@lock()
	autoplay := c.auto_advance_queue
	uid := c.user_id
	c.nodes_map[node.config.name] = node
	c.mutex.unlock()

	node.mutex.@lock()
	node.client = c
	node.auto_advance_queue = autoplay
	if node.user_id == '' && uid != '' {
		node.user_id = uid
	}
	node.mutex.unlock()
	return node
}

// get_node returns the tracked Node with the given name, or none if missing.
pub fn (mut c Client) get_node(name string) ?&Node {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.nodes_map[name] or { return none }
}

// nodes returns a snapshot slice of all registered nodes.
pub fn (mut c Client) nodes() []&Node {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	mut out := []&Node{cap: c.nodes_map.len}
	for _, node in c.nodes_map {
		out << node
	}
	return out
}

// node_count returns the number of nodes currently tracked by c.
pub fn (mut c Client) node_count() int {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.nodes_map.len
}

// best_node selects the least-loaded connected node, falling back to any registered node.
pub fn (mut c Client) best_node() ?&Node {
	mut all := c.nodes()
	if all.len == 0 {
		return none
	}
	mut best := &Node(unsafe { nil })
	mut best_load := int(0x7fffffff)
	for mut n in all {
		if n.is_connected() {
			load := n.get_stats().playing_players
			if isnil(best) || load < best_load {
				best = n
				best_load = load
			}
		}
	}
	if !isnil(best) {
		return best
	}
	return all[0]
}

// connect_all connects every registered node WebSocket in the background.
// Returns USER_ID_REQUIRED if user_id has not been set on the client.
pub fn (mut c Client) connect_all() ! {
	if c.get_user_id() == '' {
		return error('USER_ID_REQUIRED')
	}
	for mut n in c.nodes() {
		n.connect()!
	}
}

// remove_node detaches, closes, and removes the named node along with any players tracked on it.
pub fn (mut c Client) remove_node(name string) bool {
	c.mutex.@lock()
	mut node := c.nodes_map[name] or {
		c.mutex.unlock()
		return false
	}
	c.nodes_map.delete(name)
	mut dropped_guilds := []string{}
	for gid, node_name in c.player_nodes {
		if node_name == name {
			dropped_guilds << gid
		}
	}
	for gid in dropped_guilds {
		c.player_nodes.delete(gid)
		c.voices.delete(gid)
	}
	c.mutex.unlock()

	for gid in dropped_guilds {
		node.remove_queue(gid)
		node.remove_player_data(gid)
	}
	node.mutex.@lock()
	node.client = unsafe { nil }
	node.mutex.unlock()
	node.close() or {}
	return true
}

// create_player tracks a guild player on node_name (or best_node when empty) and forwards ready voice state.
pub fn (mut c Client) create_player(guild_id string, node_name string) !PlayerHandle {
	mut node := if node_name != '' {
		c.get_node(node_name) or { return error('NODE_NOT_FOUND: ${node_name}') }
	} else {
		c.best_node() or { return error('NO_NODES_AVAILABLE') }
	}

	c.mutex.@lock()
	c.player_nodes[guild_id] = node.config.name
	voice := c.voices[guild_id] or { VoiceState{} }
	c.mutex.unlock()

	if voice.ready() && (voice.channel_id or { '' }) != '' && node.get_session_id() != '' {
		node.update_voice(guild_id, voice)!
	}
	return node.player(guild_id)
}

// get_player returns the tracked PlayerHandle for guild_id, or none if untracked.
pub fn (mut c Client) get_player(guild_id string) ?PlayerHandle {
	c.mutex.rlock()
	node_name := c.player_nodes[guild_id] or {
		c.mutex.runlock()
		return none
	}
	mut node := c.nodes_map[node_name] or {
		c.mutex.runlock()
		return none
	}
	c.mutex.runlock()
	return node.player(guild_id)
}

// player_count returns the number of guild players currently tracked by c.
pub fn (mut c Client) player_count() int {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.player_nodes.len
}

// drop_player untracks guild_id and erases its queue and cached voice state from memory.
pub fn (mut c Client) drop_player(guild_id string) {
	c.mutex.@lock()
	node_name := c.player_nodes[guild_id] or { '' }
	c.player_nodes.delete(guild_id)
	c.voices.delete(guild_id)
	mut node := if node_name != '' {
		c.nodes_map[node_name] or { &Node(unsafe { nil }) }
	} else {
		&Node(unsafe { nil })
	}
	c.mutex.unlock()

	if !isnil(node) {
		node.remove_queue(guild_id)
		node.remove_player_data(guild_id)
	}
}

// destroy_player destroys the remote player on Lavalink and drops all local memory for guild_id.
pub fn (mut c Client) destroy_player(guild_id string) ! {
	mut handle := c.get_player(guild_id) or {
		c.drop_player(guild_id)
		return
	}
	defer {
		c.drop_player(guild_id)
	}
	handle.destroy()!
}

// update_voice_state records a bot VOICE_STATE_UPDATE and forwards credentials once complete.
// Returns USER_ID_REQUIRED if user_id has not been set on the client.
pub fn (mut c Client) update_voice_state(guild_id string, user_id string, session_id string, channel_id ?string) ! {
	bot_id := c.get_user_id()
	if bot_id == '' {
		return error('USER_ID_REQUIRED')
	}
	if user_id != bot_id {
		return
	}
	c.mutex.@lock()
	mut state := c.voices[guild_id] or { VoiceState{} }
	state.session_id = session_id
	state.channel_id = channel_id
	c.voices[guild_id] = state
	node_name := c.player_nodes[guild_id] or { '' }
	mut node := if node_name != '' {
		c.nodes_map[node_name] or { &Node(unsafe { nil }) }
	} else {
		&Node(unsafe { nil })
	}
	c.mutex.unlock()

	if state.ready() && (state.channel_id or { '' }) != '' && !isnil(node) && node.get_session_id() != '' {
		node.update_voice(guild_id, state) or {
			node.emit_error('Voice state forward failed for guild ${guild_id}: ${err}')
		}
	}
}

// update_voice_server records a VOICE_SERVER_UPDATE and forwards credentials once complete.
pub fn (mut c Client) update_voice_server(guild_id string, token string, endpoint ?string) {
	ep := endpoint or { return }
	c.mutex.@lock()
	mut state := c.voices[guild_id] or { VoiceState{} }
	state.token = token
	state.endpoint = ep
	c.voices[guild_id] = state
	node_name := c.player_nodes[guild_id] or { '' }
	mut node := if node_name != '' {
		c.nodes_map[node_name] or { &Node(unsafe { nil }) }
	} else {
		&Node(unsafe { nil })
	}
	c.mutex.unlock()

	if state.ready() && (state.channel_id or { '' }) != '' && !isnil(node) && node.get_session_id() != '' {
		node.update_voice(guild_id, state) or {
			node.emit_error('Voice server forward failed for guild ${guild_id}: ${err}')
		}
	}
}

// drop_voice erases cached Discord voice credentials for guild_id.
pub fn (mut c Client) drop_voice(guild_id string) {
	c.mutex.@lock()
	c.voices.delete(guild_id)
	c.mutex.unlock()
}

// enable_queue_autoplay configures automatic queue advancement on all current and future nodes.
pub fn (mut c Client) enable_queue_autoplay(enabled bool) &Client {
	c.mutex.@lock()
	c.auto_advance_queue = enabled
	c.mutex.unlock()
	for mut node in c.nodes() {
		node.enable_queue_autoplay(enabled)
	}
	return c
}

// on_ready registers a ready listener on c and returns its droppable listener ID.
pub fn (mut c Client) on_ready(handler fn (ClientReadyEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.ready_listeners << ListenerEntry[ClientReadyEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_stats registers a stats listener on c and returns its droppable listener ID.
pub fn (mut c Client) on_stats(handler fn (ClientStatsEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.stats_listeners << ListenerEntry[ClientStatsEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_disconnect registers a disconnect listener on c and returns its droppable listener ID.
pub fn (mut c Client) on_disconnect(handler fn (ClientDisconnectEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.disconnect_listeners << ListenerEntry[ClientDisconnectEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_closed registers a closed listener on c and returns its droppable listener ID.
pub fn (mut c Client) on_closed(handler fn (ClientClosedEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.closed_listeners << ListenerEntry[ClientClosedEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_error registers an error listener on c and returns its droppable listener ID.
pub fn (mut c Client) on_error(handler fn (ClientErrorEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.error_listeners << ListenerEntry[ClientErrorEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_raw registers a raw frame listener on c and returns its droppable listener ID.
pub fn (mut c Client) on_raw(handler fn (ClientRawEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.raw_listeners << ListenerEntry[ClientRawEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_player_update registers a playerUpdate listener and returns its droppable listener ID.
pub fn (mut c Client) on_player_update(handler fn (ClientPlayerUpdateEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.player_update_listeners << ListenerEntry[ClientPlayerUpdateEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_track_start registers a TrackStartEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_track_start(handler fn (ClientTrackStartEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.track_start_listeners << ListenerEntry[ClientTrackStartEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_track_end registers a TrackEndEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_track_end(handler fn (ClientTrackEndEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.track_end_listeners << ListenerEntry[ClientTrackEndEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_track_exception registers a TrackExceptionEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_track_exception(handler fn (ClientTrackExceptionEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.track_exception_listeners << ListenerEntry[ClientTrackExceptionEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_track_stuck registers a TrackStuckEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_track_stuck(handler fn (ClientTrackStuckEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.track_stuck_listeners << ListenerEntry[ClientTrackStuckEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_websocket_closed registers a WebSocketClosedEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_websocket_closed(handler fn (ClientWebSocketClosedEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.websocket_closed_listeners << ListenerEntry[ClientWebSocketClosedEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_add registers a QueueAddEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_add(handler fn (ClientQueueAddEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_add_listeners << ListenerEntry[ClientQueueAddEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_remove registers a QueueRemoveEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_remove(handler fn (ClientQueueRemoveEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_remove_listeners << ListenerEntry[ClientQueueRemoveEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_clear registers a QueueClearEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_clear(handler fn (ClientQueueClearEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_clear_listeners << ListenerEntry[ClientQueueClearEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_shuffle registers a QueueShuffleEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_shuffle(handler fn (ClientQueueShuffleEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_shuffle_listeners << ListenerEntry[ClientQueueShuffleEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_loop registers a QueueLoopEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_loop(handler fn (ClientQueueLoopEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_loop_listeners << ListenerEntry[ClientQueueLoopEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_empty registers a QueueEmptyEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_empty(handler fn (ClientQueueEmptyEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_empty_listeners << ListenerEntry[ClientQueueEmptyEvent]{
		id:      id
		handler: handler
	}
	return id
}

// on_queue_next registers a QueueNextEvent listener and returns its droppable listener ID.
pub fn (mut c Client) on_queue_next(handler fn (ClientQueueNextEvent)) u64 {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	id := c.alloc_listener_id()
	c.queue_next_listeners << ListenerEntry[ClientQueueNextEvent]{
		id:      id
		handler: handler
	}
	return id
}

// drop_listener removes the listener with id and frees its backing slice when empty.
pub fn (mut c Client) drop_listener(id u64) bool {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	return remove_listener_by_id(mut c.ready_listeners, id)
		|| remove_listener_by_id(mut c.stats_listeners, id)
		|| remove_listener_by_id(mut c.disconnect_listeners, id)
		|| remove_listener_by_id(mut c.closed_listeners, id)
		|| remove_listener_by_id(mut c.error_listeners, id)
		|| remove_listener_by_id(mut c.raw_listeners, id)
		|| remove_listener_by_id(mut c.player_update_listeners, id)
		|| remove_listener_by_id(mut c.track_start_listeners, id)
		|| remove_listener_by_id(mut c.track_end_listeners, id)
		|| remove_listener_by_id(mut c.track_exception_listeners, id)
		|| remove_listener_by_id(mut c.track_stuck_listeners, id)
		|| remove_listener_by_id(mut c.websocket_closed_listeners, id)
		|| remove_listener_by_id(mut c.queue_add_listeners, id)
		|| remove_listener_by_id(mut c.queue_remove_listeners, id)
		|| remove_listener_by_id(mut c.queue_clear_listeners, id)
		|| remove_listener_by_id(mut c.queue_shuffle_listeners, id)
		|| remove_listener_by_id(mut c.queue_loop_listeners, id)
		|| remove_listener_by_id(mut c.queue_empty_listeners, id)
		|| remove_listener_by_id(mut c.queue_next_listeners, id)
}

// drop_event erases all listeners registered for kind and releases their slice memory.
pub fn (mut c Client) drop_event(kind ClientEventKind) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	match kind {
		.ready { c.ready_listeners = []ListenerEntry[ClientReadyEvent]{} }
		.stats { c.stats_listeners = []ListenerEntry[ClientStatsEvent]{} }
		.disconnect { c.disconnect_listeners = []ListenerEntry[ClientDisconnectEvent]{} }
		.closed { c.closed_listeners = []ListenerEntry[ClientClosedEvent]{} }
		.error { c.error_listeners = []ListenerEntry[ClientErrorEvent]{} }
		.raw { c.raw_listeners = []ListenerEntry[ClientRawEvent]{} }
		.player_update { c.player_update_listeners = []ListenerEntry[ClientPlayerUpdateEvent]{} }
		.track_start { c.track_start_listeners = []ListenerEntry[ClientTrackStartEvent]{} }
		.track_end { c.track_end_listeners = []ListenerEntry[ClientTrackEndEvent]{} }
		.track_exception {
			c.track_exception_listeners = []ListenerEntry[ClientTrackExceptionEvent]{}
		}
		.track_stuck { c.track_stuck_listeners = []ListenerEntry[ClientTrackStuckEvent]{} }
		.websocket_closed {
			c.websocket_closed_listeners = []ListenerEntry[ClientWebSocketClosedEvent]{}
		}
		.queue_add { c.queue_add_listeners = []ListenerEntry[ClientQueueAddEvent]{} }
		.queue_remove { c.queue_remove_listeners = []ListenerEntry[ClientQueueRemoveEvent]{} }
		.queue_clear { c.queue_clear_listeners = []ListenerEntry[ClientQueueClearEvent]{} }
		.queue_shuffle { c.queue_shuffle_listeners = []ListenerEntry[ClientQueueShuffleEvent]{} }
		.queue_loop { c.queue_loop_listeners = []ListenerEntry[ClientQueueLoopEvent]{} }
		.queue_empty { c.queue_empty_listeners = []ListenerEntry[ClientQueueEmptyEvent]{} }
		.queue_next { c.queue_next_listeners = []ListenerEntry[ClientQueueNextEvent]{} }
	}
}

// drop_all_events erases every registered listener across all event kinds to reclaim memory.
pub fn (mut c Client) drop_all_events() {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.ready_listeners = []ListenerEntry[ClientReadyEvent]{}
	c.stats_listeners = []ListenerEntry[ClientStatsEvent]{}
	c.disconnect_listeners = []ListenerEntry[ClientDisconnectEvent]{}
	c.closed_listeners = []ListenerEntry[ClientClosedEvent]{}
	c.error_listeners = []ListenerEntry[ClientErrorEvent]{}
	c.raw_listeners = []ListenerEntry[ClientRawEvent]{}
	c.player_update_listeners = []ListenerEntry[ClientPlayerUpdateEvent]{}
	c.track_start_listeners = []ListenerEntry[ClientTrackStartEvent]{}
	c.track_end_listeners = []ListenerEntry[ClientTrackEndEvent]{}
	c.track_exception_listeners = []ListenerEntry[ClientTrackExceptionEvent]{}
	c.track_stuck_listeners = []ListenerEntry[ClientTrackStuckEvent]{}
	c.websocket_closed_listeners = []ListenerEntry[ClientWebSocketClosedEvent]{}
	c.queue_add_listeners = []ListenerEntry[ClientQueueAddEvent]{}
	c.queue_remove_listeners = []ListenerEntry[ClientQueueRemoveEvent]{}
	c.queue_clear_listeners = []ListenerEntry[ClientQueueClearEvent]{}
	c.queue_shuffle_listeners = []ListenerEntry[ClientQueueShuffleEvent]{}
	c.queue_loop_listeners = []ListenerEntry[ClientQueueLoopEvent]{}
	c.queue_empty_listeners = []ListenerEntry[ClientQueueEmptyEvent]{}
	c.queue_next_listeners = []ListenerEntry[ClientQueueNextEvent]{}
}

// event_listener_count returns the number of listeners currently tracked for kind.
pub fn (mut c Client) event_listener_count(kind ClientEventKind) int {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return match kind {
		.ready { c.ready_listeners.len }
		.stats { c.stats_listeners.len }
		.disconnect { c.disconnect_listeners.len }
		.closed { c.closed_listeners.len }
		.error { c.error_listeners.len }
		.raw { c.raw_listeners.len }
		.player_update { c.player_update_listeners.len }
		.track_start { c.track_start_listeners.len }
		.track_end { c.track_end_listeners.len }
		.track_exception { c.track_exception_listeners.len }
		.track_stuck { c.track_stuck_listeners.len }
		.websocket_closed { c.websocket_closed_listeners.len }
		.queue_add { c.queue_add_listeners.len }
		.queue_remove { c.queue_remove_listeners.len }
		.queue_clear { c.queue_clear_listeners.len }
		.queue_shuffle { c.queue_shuffle_listeners.len }
		.queue_loop { c.queue_loop_listeners.len }
		.queue_empty { c.queue_empty_listeners.len }
		.queue_next { c.queue_next_listeners.len }
	}
}

// listener_count returns the total number of event listeners tracked across all event kinds.
pub fn (mut c Client) listener_count() int {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.ready_listeners.len + c.stats_listeners.len + c.disconnect_listeners.len +
		c.closed_listeners.len + c.error_listeners.len + c.raw_listeners.len +
		c.track_start_listeners.len + c.track_end_listeners.len +
		c.track_exception_listeners.len + c.track_stuck_listeners.len +
		c.websocket_closed_listeners.len + c.queue_add_listeners.len +
		c.queue_remove_listeners.len + c.queue_clear_listeners.len +
		c.queue_shuffle_listeners.len + c.queue_loop_listeners.len +
		c.queue_empty_listeners.len + c.queue_next_listeners.len
}

// close detaches and closes all nodes, drops all players, queues, voices, and releases all listeners.
pub fn (mut c Client) close() {
	names := c.nodes().map(it.config.name)
	for name in names {
		c.remove_node(name)
	}
	c.mutex.@lock()
	c.player_nodes = map[string]string{}
	c.voices = map[string]VoiceState{}
	c.nodes_map = map[string]&Node{}
	c.mutex.unlock()
	c.drop_all_events()
}

fn (mut c Client) ensure_player_handle(mut node Node, guild_id string) PlayerHandle {
	return node.player(guild_id)
}

fn (mut c Client) emit_ready(mut node Node, ev ReadyEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.ready_listeners)
	c.mutex.runlock()
	wrapped := ClientReadyEvent{
		node:  node
		event: ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_stats(mut node Node, ev StatsEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.stats_listeners)
	c.mutex.runlock()
	wrapped := ClientStatsEvent{
		node:  node
		event: ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_disconnect(mut node Node, ev DisconnectEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.disconnect_listeners)
	c.mutex.runlock()
	wrapped := ClientDisconnectEvent{
		node:  node
		event: ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_closed(mut node Node, ev ClosedEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.closed_listeners)
	c.mutex.runlock()
	wrapped := ClientClosedEvent{
		node:  node
		event: ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_error(mut node Node, ev ErrorEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.error_listeners)
	c.mutex.runlock()
	wrapped := ClientErrorEvent{
		node:  node
		event: ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_raw(mut node Node, raw string) {
	c.mutex.rlock()
	handlers := clone_handlers(c.raw_listeners)
	c.mutex.runlock()
	wrapped := ClientRawEvent{
		node: node
		raw:  raw
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_player_update(mut node Node, ev PlayerUpdateEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.player_update_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientPlayerUpdateEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_track_start(mut node Node, ev TrackStartEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.track_start_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientTrackStartEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_track_end(mut node Node, ev TrackEndEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.track_end_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientTrackEndEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_track_exception(mut node Node, ev TrackExceptionEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.track_exception_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientTrackExceptionEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_track_stuck(mut node Node, ev TrackStuckEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.track_stuck_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientTrackStuckEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_websocket_closed(mut node Node, ev WebSocketClosedEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.websocket_closed_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientWebSocketClosedEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_add(mut node Node, ev QueueAddEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_add_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueAddEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_remove(mut node Node, ev QueueRemoveEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_remove_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueRemoveEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_clear(mut node Node, ev QueueClearEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_clear_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueClearEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_shuffle(mut node Node, ev QueueShuffleEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_shuffle_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueShuffleEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_loop(mut node Node, ev QueueLoopEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_loop_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueLoopEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_empty(mut node Node, ev QueueEmptyEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_empty_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueEmptyEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}

fn (mut c Client) emit_queue_next(mut node Node, ev QueueNextEvent) {
	c.mutex.rlock()
	handlers := clone_handlers(c.queue_next_listeners)
	c.mutex.runlock()
	if handlers.len == 0 {
		return
	}
	wrapped := ClientQueueNextEvent{
		node:   node
		player: c.ensure_player_handle(mut node, ev.guild_id)
		event:  ev
	}
	for handler in handlers {
		handler(wrapped)
	}
}
