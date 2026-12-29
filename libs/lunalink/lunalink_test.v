module lunalink

import json2
import net.http

fn test_node_config_urls() {
	plain := NodeConfig{
		host: 'localhost'
		port: 2333
	}
	assert plain.rest_url() == 'http://localhost:2333'
	assert plain.ws_url() == 'ws://localhost:2333/v4/websocket'
	assert plain.effective_client_name() == default_client_name

	tls := NodeConfig{
		host:        'lava.example.com'
		port:        443
		secure:      true
		client_name: 'MoonVine/1.0'
	}
	assert tls.rest_url() == 'https://lava.example.com:443'
	assert tls.ws_url() == 'wss://lava.example.com:443/v4/websocket'
	assert tls.effective_client_name() == 'MoonVine/1.0'
}

fn test_voice_state_ready() {
	mut v := VoiceState{}
	assert !v.ready()
	v.token = 'tok'
	assert !v.ready()
	v.endpoint = 'us-east.discord.media:443'
	assert !v.ready()
	v.session_id = 'sess'
	assert v.ready()
}

fn test_track_end_reason() {
	assert parse_track_end_reason('finished') == .finished
	assert parse_track_end_reason('loadFailed') == .load_failed
	assert parse_track_end_reason('stopped') == .stopped
	assert parse_track_end_reason('replaced') == .replaced
	assert parse_track_end_reason('cleanup') == .cleanup
	assert parse_track_end_reason('other') == .unknown

	assert TrackEndReason.finished.may_start_next()
	assert TrackEndReason.load_failed.may_start_next()
	assert !TrackEndReason.stopped.may_start_next()
	assert !TrackEndReason.replaced.may_start_next()
	assert !TrackEndReason.cleanup.may_start_next()
}

fn test_encode_update_player_stop_uses_null() {
	raw := encode_update_player_payload(UpdatePlayerParams{
		track: UpdateTrackParams{
			stop: true
		}
	})
	decoded := json2.decode[map[string]json2.Any](raw) or { panic(err) }
	track_map := (decoded['track'] or { panic('missing track') }).as_map()
	assert 'encoded' in track_map
	assert (track_map['encoded'] or { panic('missing encoded') }) is json2.Null
}

fn test_encode_update_player_play_and_voice() {
	raw := encode_update_player_payload(UpdatePlayerParams{
		track:    UpdateTrackParams{
			encoded: 'AAA='
		}
		position: 1500
		volume:   75
		paused:   false
		voice:    VoiceState{
			token:      'tok'
			endpoint:   'ep'
			session_id: 'sid'
			channel_id: '123'
		}
		filters:  Filters{
			timescale: Timescale{
				speed: 1.25
			}
		}
	})
	decoded := json2.decode[map[string]json2.Any](raw) or { panic(err) }
	track_map := (decoded['track'] or { panic('missing track') }).as_map()
	assert (track_map['encoded'] or { panic('missing encoded') }).str() == 'AAA='
	assert (decoded['position'] or { panic('missing position') }).int() == 1500
	assert (decoded['volume'] or { panic('missing volume') }).int() == 75
	assert (decoded['paused'] or { panic('missing paused') }).bool() == false
	voice_map := (decoded['voice'] or { panic('missing voice') }).as_map()
	assert (voice_map['token'] or { panic('missing token') }).str() == 'tok'
	assert (voice_map['endpoint'] or { panic('missing endpoint') }).str() == 'ep'
	assert (voice_map['sessionId'] or { panic('missing sessionId') }).str() == 'sid'
	assert (voice_map['channelId'] or { panic('missing channelId') }).str() == '123'
	filters_map := (decoded['filters'] or { panic('missing filters') }).as_map()
	timescale_map := (filters_map['timescale'] or { panic('missing timescale') }).as_map()
	assert (timescale_map['speed'] or { panic('missing speed') }).f64() == 1.25
}

@[heap]
struct TestCapture {
mut:
	ready_sid     string
	end_reason    TrackEndReason = .unknown
	end_raw       string
	started_title string
	err_count     int
}

fn test_node_handle_frame_events() {
	mut node := new_node(NodeConfig{}, '12345')
	mut cap := &TestCapture{}

	node.on_ready(fn [mut cap] (ev ReadyEvent) {
		cap.ready_sid = ev.session_id
	})
	node.on_track_start(fn [mut cap] (ev TrackStartEvent) {
		cap.started_title = ev.track.info.title
	})
	node.on_track_end(fn [mut cap] (ev TrackEndEvent) {
		cap.end_reason = ev.reason
		cap.end_raw = ev.raw_reason
	})
	node.on_error(fn [mut cap] (_ev ErrorEvent) {
		cap.err_count++
	})

	node.handle_frame('{"op":"ready","resumed":false,"sessionId":"abc123"}')
	assert node.get_session_id() == 'abc123'
	assert cap.ready_sid == 'abc123'

	node.handle_frame('{"op":"stats","players":2,"playingPlayers":1,"uptime":999,"memory":{"free":1,"used":2,"allocated":3,"reservable":4},"cpu":{"cores":8,"systemLoad":0.1,"lavalinkLoad":0.2}}')
	assert node.get_stats().playing_players == 1
	assert node.get_stats().cpu.cores == 8

	track_json := '{"encoded":"XYZ","info":{"identifier":"id1","isSeekable":true,"author":"A","length":1000,"isStream":false,"position":0,"title":"Song","sourceName":"youtube"}}'
	node.handle_frame('{"op":"event","type":"TrackStartEvent","guildId":"g1","track":${track_json}}')
	assert cap.started_title == 'Song'

	node.handle_frame('{"op":"event","type":"TrackEndEvent","guildId":"g1","track":${track_json},"reason":"loadFailed"}')
	assert cap.end_reason == .load_failed
	assert cap.end_raw == 'loadFailed'
	assert cap.err_count == 0
}

@[heap]
struct MockRestTransport {
mut:
	last_method http.Method
	last_url    string
	last_body   string
	last_auth   string
	response    http.Response
}

fn (mut m MockRestTransport) do_request(req HttpRequest) !http.Response {
	m.last_method = req.method
	m.last_url = req.url
	m.last_body = req.body
	m.last_auth = req.headers['Authorization'] or { '' }
	return m.response
}

fn test_custom_rest_transport_with_v4_driver() {
	mut mock := &MockRestTransport{
		response: http.Response{
			status_code: 200
			body:        '{"loadType":"empty","data":{}}'
		}
	}
	mut node := new_node(NodeConfig{
		host:     '127.0.0.1'
		port:     2333
		password: 'secret'
	}, '12345')
	node.set_rest_transport(mock)

	assert node.driver_id() == 'lavalink@v4'
	res := node.load_tracks('ytsearch:test') or { panic(err) }
	assert res.load_type == .empty
	assert mock.last_method == .get
	assert mock.last_url == 'http://127.0.0.1:2333/v4/loadtracks?identifier=ytsearch%3Atest'
	assert mock.last_auth == 'secret'
}

@[heap]
struct MockV3Driver {
mut:
	last_guild  string
	last_volume int
	destroyed   bool
}

fn (_ MockV3Driver) id() string {
	return 'mock/v3'
}

fn (_ MockV3Driver) ws_url(config NodeConfig) string {
	scheme := if config.secure { 'wss' } else { 'ws' }
	return '${scheme}://${config.host}:${config.port}/'
}

fn (_ MockV3Driver) ws_headers(ctx DriverContext) map[string]string {
	mut h := map[string]string{}
	h['Authorization'] = ctx.config.password
	h['User-Id'] = ctx.user_id
	h['Client-Name'] = ctx.config.effective_client_name()
	if ctx.session_id != '' {
		h['Resume-Key'] = ctx.session_id
	}
	return h
}

fn (_ MockV3Driver) decode_ws_event(raw string) !WsEvent {
	if raw == 'MOCK_READY' {
		return ReadyEvent{
			resumed:    true
			session_id: 'v3-resume-key'
		}
	}
	return IgnoredEvent{
		op: 'custom'
	}
}

fn (_ MockV3Driver) load_tracks(_ DriverContext, _ string) !LoadResult {
	return LoadResult{
		load_type: .empty
	}
}

fn (_ MockV3Driver) decode_track(_ DriverContext, _ string) !Track {
	return Track{}
}

fn (_ MockV3Driver) decode_tracks(_ DriverContext, _ []string) ![]Track {
	return []Track{}
}

fn (_ MockV3Driver) get_players(_ DriverContext) ![]Player {
	return []Player{}
}

fn (_ MockV3Driver) get_player(_ DriverContext, guild_id string) !Player {
	return Player{
		guild_id: guild_id
	}
}

fn (mut d MockV3Driver) update_player(mut _ctx DriverContext, guild_id string, params UpdatePlayerParams) !Player {
	d.last_guild = guild_id
	d.last_volume = params.volume or { -1 }
	return Player{
		guild_id: guild_id
		volume:   d.last_volume
	}
}

fn (mut d MockV3Driver) destroy_player(mut _ctx DriverContext, guild_id string) ! {
	d.last_guild = guild_id
	d.destroyed = true
}

fn (mut _ MockV3Driver) update_session(mut _ctx DriverContext, params UpdateSessionParams) !Session {
	return Session{
		resuming: params.resuming or { false }
		timeout:  params.timeout or { 0 }
	}
}

fn (_ MockV3Driver) get_info(_ DriverContext) !Info {
	return Info{}
}

fn (_ MockV3Driver) get_version(_ DriverContext) !string {
	return '3.7.12'
}

fn (_ MockV3Driver) get_stats(_ DriverContext) !StatsEvent {
	return StatsEvent{}
}

fn test_custom_driver_with_node_and_player_handle() {
	mut drv := &MockV3Driver{}
	mut node := new_node_with_driver(NodeConfig{
		host:     '127.0.0.1'
		port:     2333
		password: 'pw'
	}, '999', drv)

	assert node.driver_id() == 'mock/v3'
	assert node.driver.ws_url(node.config) == 'ws://127.0.0.1:2333/'

	node.dispatch_raw('MOCK_READY')
	assert node.get_session_id() == 'v3-resume-key'
	assert node.is_resumed()

	headers := node.driver.ws_headers(node.driver_context())
	assert headers['Resume-Key'] == 'v3-resume-key'

	mut player := node.player('guild-42')
	updated := player.set_volume(65) or { panic(err) }
	assert updated.volume == 65
	assert drv.last_guild == 'guild-42'
	assert drv.last_volume == 65

	player.destroy() or { panic(err) }
	assert drv.destroyed
	assert (node.get_version() or { panic(err) }) == '3.7.12'
}

fn make_test_track(id string, title string, length i64) Track {
	return Track{
		encoded: 'ENC_${id}'
		info:    TrackInfo{
			identifier:  id
			is_seekable: true
			author:      'Artist'
			length:      length
			is_stream:   false
			position:    0
			title:       title
			source_name: 'youtube'
		}
	}
}

@[heap]
struct QueueCapture {
mut:
	added_count   int
	removed_title string
	cleared_count int
	shuffled_size int
	last_loop     LoopMode = .off
	empty_count   int
	next_titles   []string
	global_next   []string
}

fn test_queue_operations_and_events() {
	mut node := new_node(NodeConfig{}, '111')
	mut cap := &QueueCapture{}

	node.on_queue_next(fn [mut cap] (ev QueueNextEvent) {
		cap.global_next << '${ev.guild_id}:${ev.current.track.info.title}'
	})

	mut q := node.queue('g1')
	q.on_add(fn [mut cap] (ev QueueAddEvent) {
		cap.added_count += ev.tracks.len
	})
	q.on_remove(fn [mut cap] (ev QueueRemoveEvent) {
		cap.removed_title = ev.track.track.info.title
	})
	q.on_clear(fn [mut cap] (ev QueueClearEvent) {
		cap.cleared_count = ev.removed
	})
	q.on_shuffle(fn [mut cap] (ev QueueShuffleEvent) {
		cap.shuffled_size = ev.size
	})
	q.on_loop(fn [mut cap] (ev QueueLoopEvent) {
		cap.last_loop = ev.mode
	})
	q.on_empty(fn [mut cap] (_ev QueueEmptyEvent) {
		cap.empty_count++
	})
	q.on_next(fn [mut cap] (ev QueueNextEvent) {
		cap.next_titles << ev.current.track.info.title
	})

	t1 := make_test_track('1', 'One', 1000)
	t2 := make_test_track('2', 'Two', 2000)
	t3 := make_test_track('3', 'Three', 3000)
	t4 := make_test_track('4', 'Four', 4000)

	q.add(t1, 'u1')
	q.add_many([t3, t4], 'u2')
	q.insert(1, t2, 'u3') or { panic(err) }
	assert cap.added_count == 4
	assert q.len() == 4
	assert q.total_duration_ms() == 10000

	q.move(3, 0) or { panic(err) }
	assert (q.at(0) or { panic('missing') }).track.info.title == 'Four'
	removed := q.remove(0) or { panic(err) }
	assert removed.track.info.title == 'Four'
	assert cap.removed_title == 'Four'

	// Advance through queue: One -> Two -> Three -> empty
	assert (q.next() or { panic('expected t1') }).track.info.title == 'One'
	assert (q.next() or { panic('expected t2') }).track.info.title == 'Two'
	assert (q.back() or { panic('expected back to t1') }).track.info.title == 'One'
	assert (q.skip_to(1) or { panic('expected skip to t3') }).track.info.title == 'Three'

	// Track loop keeps repeating Three
	q.set_loop(.track)
	assert cap.last_loop == .track
	assert (q.next() or { panic('expected looped t3') }).track.info.title == 'Three'

	// Queue loop rotates Three back onto the queue
	q.set_loop(.queue)
	assert (q.next() or { panic('expected queue-looped t3') }).track.info.title == 'Three'

	// Turn loop off -> empty
	q.set_loop(.off)
	assert q.next() == none
	assert cap.empty_count == 1
	assert cap.next_titles.len == 6
	assert cap.global_next.len == 6

	q.add_many([t1, t2, t3], 'u4')
	q.shuffle()
	assert cap.shuffled_size == 3
	assert q.clear() == 3
	assert cap.cleared_count == 3
	assert q.is_empty()
}

@[heap]
struct AutoPlayCaptureDriver {
mut:
	played  []string
	stopped int
}

fn (_ AutoPlayCaptureDriver) id() string {
	return 'mock/autoplay'
}

fn (_ AutoPlayCaptureDriver) ws_url(cfg NodeConfig) string {
	return cfg.ws_url()
}

fn (_ AutoPlayCaptureDriver) ws_headers(_ DriverContext) map[string]string {
	return map[string]string{}
}

fn (_ AutoPlayCaptureDriver) decode_ws_event(raw string) !WsEvent {
	return LavalinkV4Driver{}.decode_ws_event(raw)
}

fn (_ AutoPlayCaptureDriver) load_tracks(_ DriverContext, _ string) !LoadResult {
	return LoadResult{
		load_type: .empty
	}
}

fn (_ AutoPlayCaptureDriver) decode_track(_ DriverContext, _ string) !Track {
	return Track{}
}

fn (_ AutoPlayCaptureDriver) decode_tracks(_ DriverContext, _ []string) ![]Track {
	return []Track{}
}

fn (_ AutoPlayCaptureDriver) get_players(_ DriverContext) ![]Player {
	return []Player{}
}

fn (_ AutoPlayCaptureDriver) get_player(_ DriverContext, guild_id string) !Player {
	return Player{
		guild_id: guild_id
	}
}

fn (mut d AutoPlayCaptureDriver) update_player(mut _ctx DriverContext, guild_id string, params UpdatePlayerParams) !Player {
	if tr := params.track {
		if tr.stop {
			d.stopped++
		} else if enc := tr.encoded {
			d.played << enc
		}
	}
	return Player{
		guild_id: guild_id
	}
}

fn (mut _ AutoPlayCaptureDriver) destroy_player(mut _ctx DriverContext, _ string) ! {}

fn (mut _ AutoPlayCaptureDriver) update_session(mut _ctx DriverContext, params UpdateSessionParams) !Session {
	return Session{
		resuming: params.resuming or { false }
		timeout:  params.timeout or { 0 }
	}
}

fn (_ AutoPlayCaptureDriver) get_info(_ DriverContext) !Info {
	return Info{}
}

fn (_ AutoPlayCaptureDriver) get_version(_ DriverContext) !string {
	return '4.0.0'
}

fn (_ AutoPlayCaptureDriver) get_stats(_ DriverContext) !StatsEvent {
	return StatsEvent{}
}

fn test_node_queue_autoplay_and_player_handle() {
	mut drv := &AutoPlayCaptureDriver{}
	mut node := new_node_with_driver(NodeConfig{}, 'bot-1', drv)
	node.enable_queue_autoplay(true)
	node.set_session_id('sess-1')

	mut p := node.player('g-1')
	p.enqueue_many([make_test_track('A', 'Alpha', 1000), make_test_track('B', 'Beta', 2000)], 'user-1') or {
		panic(err)
	}
	assert drv.played == ['ENC_A']

	// stopped reason must NOT auto-advance
	t_json := '{"encoded":"ENC_A","info":{"identifier":"A","isSeekable":true,"author":"Artist","length":1000,"isStream":false,"position":0,"title":"Alpha","sourceName":"youtube"}}'
	node.dispatch_raw('{"op":"event","type":"TrackEndEvent","guildId":"g-1","track":${t_json},"reason":"stopped"}')
	assert drv.played == ['ENC_A']

	// finished reason auto-advances to ENC_B
	node.dispatch_raw('{"op":"event","type":"TrackEndEvent","guildId":"g-1","track":${t_json},"reason":"finished"}')
	assert drv.played == ['ENC_A', 'ENC_B']

	// skip when empty stops the player
	step := p.skip() or { panic(err) }
	assert step.track == none
	assert drv.stopped == 1
	node.remove_queue('g-1')
	assert node.get_queue('g-1') == none
}

@[heap]
struct ClientCapture {
mut:
	ready_node_name string
	started_node    string
	started_guild   string
	queue_next_cnt  int
	raw_cnt         int
}

fn test_client_events_tracking_and_dropping() {
	mut client := new_client(user_id: 'bot-42')
	client.enable_queue_autoplay(true)

	mut drv1 := &AutoPlayCaptureDriver{}
	mut node1 := client.add_node_with_driver(NodeConfig{
		name: 'primary'
		host: '127.0.0.1'
		port: 2333
	}, drv1)
	assert client.node_count() == 1
	assert (client.best_node() or { panic('missing node') }).config.name == 'primary'

	mut cap := &ClientCapture{}
	ready_id := client.on_ready(fn [mut cap] (ev ClientReadyEvent) {
		cap.ready_node_name = ev.node.config.name
	})
	client.on_track_start(fn [mut cap] (ev ClientTrackStartEvent) {
		cap.started_node = ev.node.config.name
		cap.started_guild = ev.player.guild_id
		// Verify we can call methods directly on both node and player
		assert ev.node.driver_id() == 'mock/autoplay'
		mut player := ev.player
		assert player.queue().guild_id == ev.event.guild_id
	})
	client.on_queue_next(fn [mut cap] (_ev ClientQueueNextEvent) {
		cap.queue_next_cnt++
	})
	raw_id := client.on_raw(fn [mut cap] (_ev ClientRawEvent) {
		cap.raw_cnt++
	})
	assert client.listener_count() == 4
	assert client.event_listener_count(.ready) == 1

	// Fire ready and track start
	node1.dispatch_raw('{"op":"ready","resumed":false,"sessionId":"s-1"}')
	assert cap.ready_node_name == 'primary'
	assert cap.raw_cnt == 1

	mut p := client.create_player('guild-9', '') or { panic(err) }
	assert client.player_count() == 1
	p.enqueue(make_test_track('1', 'Track One', 1500), 'u1') or { panic(err) }
	assert cap.queue_next_cnt == 1

	t_json := '{"encoded":"ENC_1","info":{"identifier":"1","isSeekable":true,"author":"Artist","length":1500,"isStream":false,"position":0,"title":"Track One","sourceName":"youtube"}}'
	node1.dispatch_raw('{"op":"event","type":"TrackStartEvent","guildId":"guild-9","track":${t_json}}')
	assert cap.started_node == 'primary'
	assert cap.started_guild == 'guild-9'

	// Drop single listener ID -> stops firing
	assert cap.raw_cnt == 2
	assert client.drop_listener(raw_id)
	assert !client.drop_listener(raw_id)
	assert client.event_listener_count(.raw) == 0
	node1.dispatch_raw('{"op":"ready","resumed":false,"sessionId":"s-1"}')
	assert cap.raw_cnt == 2

	// Drop entire event kind
	client.drop_event(.ready)
	assert client.event_listener_count(.ready) == 0
	assert !client.drop_listener(ready_id)

	// Drop player erases tracking and queue
	client.drop_player('guild-9')
	assert client.player_count() == 0
	assert client.get_player('guild-9') == none
	assert node1.get_queue('guild-9') == none

	// Remove node detaches client so stale events stop firing
	cap.started_node = ''
	assert client.remove_node('primary')
	assert client.node_count() == 0
	node1.dispatch_raw('{"op":"event","type":"TrackStartEvent","guildId":"guild-9","track":${t_json}}')
	assert cap.started_node == ''

	// drop_all_events releases all remaining listeners
	client.drop_all_events()
	assert client.listener_count() == 0
	client.close()
}

@[heap]
struct ClosedCapture {
mut:
	node_reason      string
	node_attempts    int
	client_node_name string
	client_closed    bool
	client_nodes_len int
	client_players   int
	error_count      int
}

fn test_node_closed_event_removes_node_players_and_queues() {
	mut client := new_client(user_id: 'bot-42')
	mut drv := &AutoPlayCaptureDriver{}
	mut node := client.add_node_with_driver(NodeConfig{
		name:                   'primary'
		host:                   '127.0.0.1'
		port:                   2333
		max_reconnect_attempts: 3
	}, drv)

	mut p := client.create_player('guild-1', 'primary') or { panic(err) }
	p.queue().add(make_test_track('1', 'Track One', 1500), 'u1')
	client.update_voice_server('guild-1', 'tok', 'ep')
	assert client.node_count() == 1
	assert client.player_count() == 1
	assert node.get_queue('guild-1') != none

	mut cap := &ClosedCapture{}
	node.on_closed(fn [mut cap] (ev ClosedEvent) {
		cap.node_reason = ev.reason
		cap.node_attempts = ev.attempts
	})
	closed_id := client.on_closed(fn [mut client, mut cap] (ev ClientClosedEvent) {
		cap.client_node_name = ev.node.config.name
		cap.client_closed = ev.node.is_closed()
		cap.client_nodes_len = client.node_count()
		cap.client_players = client.player_count()
	})
	client.on_error(fn [mut cap] (_ev ErrorEvent) {
		cap.error_count++
	})
	assert client.event_listener_count(.closed) == 1

	node.handle_reconnect_exhausted(3)

	assert cap.error_count == 1
	assert cap.node_attempts == 3
	assert cap.node_reason == 'Reached max reconnect attempts (3)'
	assert cap.client_node_name == 'primary'
	assert cap.client_closed
	assert cap.client_nodes_len == 0
	assert cap.client_players == 0
	assert node.is_closed()
	assert client.get_node('primary') == none
	assert client.get_player('guild-1') == none
	assert node.get_queue('guild-1') == none
	assert client.drop_listener(closed_id)
	assert client.event_listener_count(.closed) == 0
	client.close()
}

fn test_player_custom_data_safemap() {
	mut client := new_client(user_id: 'bot-42')
	mut drv := &AutoPlayCaptureDriver{}
	mut node := client.add_node_with_driver(NodeConfig{
		name: 'primary'
	}, drv)

	mut p1 := client.create_player('guild-1', 'primary') or { panic(err) }
	p1.set_data('text_channel_id', '999888')
	p1.set_data('volume_boost', 2)
	p1.set_data('announce', true)

	// Another PlayerHandle for the same guild sees the exact same thread-safe data
	mut p2 := client.get_player('guild-1') or { panic('missing player') }
	assert p2.has_data('text_channel_id')
	assert (p2.get_data('text_channel_id') or { panic('missing') }) == PlayerDataValue('999888')
	assert (p2.get_data('volume_boost') or { panic('missing') }) == PlayerDataValue(2)
	assert (p2.get_data('announce') or { panic('missing') }) == PlayerDataValue(true)
	assert p2.data().len() == 3

	p2.delete_data('volume_boost')
	assert !p1.has_data('volume_boost')
	assert p1.data().len() == 2

	// drop_player cleans up custom data
	client.drop_player('guild-1')
	assert node.get_player_data('guild-1') == none
	client.close()
}

fn test_player_reset_keeps_player_and_clears_state() {
	mut client := new_client(user_id: 'bot-42')
	mut drv := &AutoPlayCaptureDriver{}
	mut node := client.add_node_with_driver(NodeConfig{
		name: 'primary'
	}, drv)
	node.set_session_id('sess-1')

	mut p := client.create_player('guild-reset', 'primary') or { panic(err) }
	p.enqueue_many([make_test_track('1', 'One', 1000), make_test_track('2', 'Two', 2000)], 'u1') or {
		panic(err)
	}
	p.queue().set_loop(.queue)
	p.set_data('text_id', '12345')

	p.reset() or { panic(err) }

	assert drv.stopped == 1
	assert client.get_player('guild-reset') != none
	assert p.queue().get_current() == none
	assert p.queue().is_empty()
	assert p.queue().get_previous().len == 0
	assert p.queue().get_loop() == .off
	assert node.get_player_data('guild-reset') == none
	client.close()
}
