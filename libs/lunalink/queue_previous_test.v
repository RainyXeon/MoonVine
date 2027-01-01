module lunalink

fn make_previous_test_track(id string, title string) Track {
	return Track{
		encoded: 'enc_${id}'
		info:    TrackInfo{
			identifier: id
			title:      title
			author:     'Tester'
			length:     1000
		}
	}
}

@[heap]
struct PreviousMockDriver {
mut:
	played []string
}

fn (_ PreviousMockDriver) id() string {
	return 'mock/previous'
}

fn (_ PreviousMockDriver) ws_url(cfg NodeConfig) string {
	return cfg.ws_url()
}

fn (_ PreviousMockDriver) ws_headers(_ DriverContext) map[string]string {
	return map[string]string{}
}

fn (_ PreviousMockDriver) decode_ws_event(raw string) !WsEvent {
	return LavalinkV4Driver{}.decode_ws_event(raw)
}

fn (_ PreviousMockDriver) load_tracks(_ DriverContext, _ string) !LoadResult {
	return LoadResult{
		load_type: .empty
	}
}

fn (_ PreviousMockDriver) decode_track(_ DriverContext, _ string) !Track {
	return Track{}
}

fn (_ PreviousMockDriver) decode_tracks(_ DriverContext, _ []string) ![]Track {
	return []Track{}
}

fn (_ PreviousMockDriver) get_players(_ DriverContext) ![]Player {
	return []Player{}
}

fn (_ PreviousMockDriver) get_player(_ DriverContext, guild_id string) !Player {
	return Player{
		guild_id: guild_id
		state:    PlayerState{
			position:  12345
			connected: true
		}
	}
}

fn (mut d PreviousMockDriver) update_player(mut _ctx DriverContext, guild_id string, params UpdatePlayerParams) !Player {
	if tr := params.track {
		if enc := tr.encoded {
			d.played << enc
		}
	}
	return Player{
		guild_id: guild_id
	}
}

fn (mut _ PreviousMockDriver) destroy_player(mut _ctx DriverContext, _ string) ! {}

fn (mut _ PreviousMockDriver) update_session(mut _ctx DriverContext, _ UpdateSessionParams) !Session {
	return Session{}
}

fn (_ PreviousMockDriver) get_info(_ DriverContext) !Info {
	return Info{}
}

fn (_ PreviousMockDriver) get_version(_ DriverContext) !string {
	return '4.0.0'
}

fn (_ PreviousMockDriver) get_stats(_ DriverContext) !StatsEvent {
	return StatsEvent{}
}

fn test_player_previous_rewinds_queue() {
	mut drv := &PreviousMockDriver{}
	mut node := new_node_with_driver(NodeConfig{}, '111', drv)
	node.dispatch_raw('{"op":"ready","resumed":false,"sessionId":"sess-1"}')
	mut p := node.player('g-prev')

	t1 := make_previous_test_track('1', 'One')
	t2 := make_previous_test_track('2', 'Two')
	t3 := make_previous_test_track('3', 'Three')

	assert !p.can_previous()
	p.enqueue_many([t1, t2, t3], 'u1') or { panic(err) }
	// Now current = One, queue = [Two, Three], previous = []
	assert !p.can_previous()
	p.skip() or { panic(err) }
	// Now current = Two, queue = [Three], previous = [One]
	assert p.can_previous()
	assert (p.queue().get_current() or { panic('missing') }).track.info.title == 'Two'
	assert p.queue().get_previous().map(it.track.info.title) == ['One']
	assert p.queue().list().map(it.track.info.title) == ['Three']

	step := p.previous() or { panic(err) }
	assert !p.can_previous()
	assert (step.track or { panic('expected previous track') }).track.info.title == 'One'
	assert (p.queue().get_current() or { panic('missing') }).track.info.title == 'One'
	assert p.queue().get_previous().len == 0
	assert p.queue().list().map(it.track.info.title) == ['Two', 'Three']
	assert drv.played == ['enc_1', 'enc_2', 'enc_1']
}

fn test_player_skip_to_jumps_and_archives_history() {
	mut drv := &PreviousMockDriver{}
	mut node := new_node_with_driver(NodeConfig{}, '111', drv)
	node.dispatch_raw('{"op":"ready","resumed":false,"sessionId":"sess-1"}')
	mut p := node.player('g-skipto')

	t1 := make_previous_test_track('1', 'One')
	t2 := make_previous_test_track('2', 'Two')
	t3 := make_previous_test_track('3', 'Three')
	t4 := make_previous_test_track('4', 'Four')

	p.enqueue_many([t1, t2, t3, t4], 'u1') or { panic(err) }
	// Now current = One, queue = [Two, Three, Four], previous = []
	// Skip to index 1 (Three)
	step := p.skip_to(1) or { panic(err) }
	assert (step.track or { panic('expected target track') }).track.info.title == 'Three'
	assert (p.queue().get_current() or { panic('missing') }).track.info.title == 'Three'
	assert p.queue().get_previous().map(it.track.info.title) == ['One', 'Two']
	assert p.queue().list().map(it.track.info.title) == ['Four']
	assert p.can_previous()
	assert drv.played == ['enc_1', 'enc_3']

	// Out-of-range index returns an error without mutating state.
	if _ := p.skip_to(5) {
		assert false, 'expected QUEUE_INDEX_OUT_OF_RANGE'
	}
	assert (p.queue().get_current() or { panic('missing') }).track.info.title == 'Three'
	assert p.queue().list().map(it.track.info.title) == ['Four']
	assert (p.position() or { panic(err) }) == 12345
}
