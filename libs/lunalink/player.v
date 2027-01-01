module lunalink

// PlayerHandle binds a Node and guild ID together for concise player operations.
pub struct PlayerHandle {
pub:
	guild_id string
pub mut:
	node &Node
}

// player returns a PlayerHandle scoped to guild_id on this node.
pub fn (mut n Node) player(guild_id string) PlayerHandle {
	return PlayerHandle{
		node:     n
		guild_id: guild_id
	}
}

// get fetches the current Player state from Lavalink.
pub fn (mut p PlayerHandle) get() !Player {
	return p.node.get_player(p.guild_id)
}

// position returns the current playback position in milliseconds from Lavalink.
pub fn (mut p PlayerHandle) position() !i64 {
	player := p.get()!
	return player.state.position
}

// play starts playing an encoded track string.
pub fn (mut p PlayerHandle) play(encoded_track string, opts PlayOptions) !Player {
	return p.node.play(p.guild_id, encoded_track, opts)
}

// play_identifier starts playing a track identifier or URL directly.
pub fn (mut p PlayerHandle) play_identifier(identifier string, opts PlayOptions) !Player {
	return p.node.play_identifier(p.guild_id, identifier, opts)
}

// stop stops current track playback.
pub fn (mut p PlayerHandle) stop() !Player {
	return p.node.stop(p.guild_id)
}

// pause pauses or resumes playback.
pub fn (mut p PlayerHandle) pause(paused bool) !Player {
	return p.node.pause(p.guild_id, paused)
}

// set_volume updates player volume (0-1000).
pub fn (mut p PlayerHandle) set_volume(volume int) !Player {
	return p.node.set_volume(p.guild_id, volume)
}

// seek jumps playback to position_ms milliseconds.
pub fn (mut p PlayerHandle) seek(position_ms i64) !Player {
	return p.node.seek(p.guild_id, position_ms)
}

// set_filters replaces the player's active audio filters.
pub fn (mut p PlayerHandle) set_filters(filters Filters) !Player {
	return p.node.set_filters(p.guild_id, filters)
}

// update_voice forwards Discord voice state and server credentials to Lavalink.
pub fn (mut p PlayerHandle) update_voice(voice VoiceState) !Player {
	return p.node.update_voice(p.guild_id, voice)
}

// update applies a raw UpdatePlayerParams patch to this player.
pub fn (mut p PlayerHandle) update(params UpdatePlayerParams) !Player {
	return p.node.update_player(p.guild_id, params)
}

// destroy destroys this player on Lavalink.
pub fn (mut p PlayerHandle) destroy() ! {
	p.node.destroy_player(p.guild_id)!
}

// reset stops playback, clears the guild queue and custom data, and restores initial player settings without destroying the player.
pub fn (mut p PlayerHandle) reset() !Player {
	mut q := p.queue()
	q.reset()
	q.set_loop(.off)
	p.clear_data()
	return p.update(UpdatePlayerParams{
		track:   UpdateTrackParams{
			stop: true
		}
		volume:  100
		paused:  false
		filters: Filters{}
	})
}

// queue returns the guild Queue attached to this player's Node.
pub fn (mut p PlayerHandle) queue() &Queue {
	return p.node.queue(p.guild_id)
}

// data returns the thread-safe custom data SafeMap for this guild player.
pub fn (mut p PlayerHandle) data() &SafeMap[string, PlayerDataValue] {
	return p.node.player_data(p.guild_id)
}

// set_data stores a custom value under key on this guild player's thread-safe data map.
pub fn (mut p PlayerHandle) set_data(key string, val PlayerDataValue) {
	mut d := p.data()
	d.set(key, val)
}

// get_data returns the custom value stored under key for this guild player, or none if missing.
pub fn (mut p PlayerHandle) get_data(key string) ?PlayerDataValue {
	mut d := p.node.get_player_data(p.guild_id) or { return none }
	return d.get(key)
}

// has_data reports whether key exists in this guild player's custom data map.
pub fn (mut p PlayerHandle) has_data(key string) bool {
	mut d := p.node.get_player_data(p.guild_id) or { return false }
	return d.has(key)
}

// delete_data removes key from this guild player's custom data map.
pub fn (mut p PlayerHandle) delete_data(key string) {
	if mut d := p.node.get_player_data(p.guild_id) {
		d.delete(key)
	}
}

// clear_data removes all custom values stored for this guild player.
pub fn (mut p PlayerHandle) clear_data() {
	p.node.remove_player_data(p.guild_id)
}

// enqueue appends track to the guild queue and starts playback immediately if nothing is playing.
pub fn (mut p PlayerHandle) enqueue(track Track, requester string) !QueueTrack {
	mut q := p.queue()
	qt := q.add(track, requester)
	if q.get_current() == none {
		if next_qt := q.next() {
			p.play(next_qt.track.encoded, PlayOptions{})!
		}
	}
	return qt
}

// enqueue_many appends multiple tracks to the guild queue and starts playback immediately if idle.
pub fn (mut p PlayerHandle) enqueue_many(tracks []Track, requester string) ![]QueueTrack {
	mut q := p.queue()
	added := q.add_many(tracks, requester)
	if added.len > 0 && q.get_current() == none {
		if next_qt := q.next() {
			p.play(next_qt.track.encoded, PlayOptions{})!
		}
	}
	return added
}

// QueueStep holds the optional track selected by PlayerHandle.skip or PlayerHandle.back.
pub struct QueueStep {
pub:
	track ?QueueTrack
}

// skip advances the queue and plays the next track, or stops the player if the queue becomes empty.
pub fn (mut p PlayerHandle) skip() !QueueStep {
	mut q := p.queue()
	if next_qt := q.next() {
		p.play(next_qt.track.encoded, PlayOptions{})!
		return QueueStep{
			track: next_qt
		}
	}
	p.stop()!
	return QueueStep{}
}

// back steps to the previous track in history and starts playing it, if one exists.
pub fn (mut p PlayerHandle) back() !QueueStep {
	mut q := p.queue()
	if prev_qt := q.back() {
		p.play(prev_qt.track.encoded, PlayOptions{})!
		return QueueStep{
			track: prev_qt
		}
	}
	return QueueStep{}
}

// previous rewinds the queue to the previous track in history and starts playing it, if one exists.
pub fn (mut p PlayerHandle) previous() !QueueStep {
	return p.back()
}

// can_previous reports whether there is a previous track in history available to rewind to.
pub fn (mut p PlayerHandle) can_previous() bool {
	mut q := p.queue()
	return q.has_previous()
}

// skip_to jumps to the upcoming track at index (0-based), archives skipped tracks into history, and starts playing it.
pub fn (mut p PlayerHandle) skip_to(index int) !QueueStep {
	mut q := p.queue()
	target := q.skip_to(index)!
	p.play(target.track.encoded, PlayOptions{})!
	return QueueStep{
		track: target
	}
}
