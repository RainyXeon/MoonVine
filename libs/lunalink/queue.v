module lunalink

import rand
import sync

// default_queue_history_limit is the default maximum number of played tracks retained in Queue history.
pub const default_queue_history_limit = 50

// LoopMode controls how Queue advances after a track ends.
pub enum LoopMode {
	off
	track
	queue
}

// QueueTrack pairs a Lavalink Track with optional requester metadata.
pub struct QueueTrack {
pub:
	track     Track
	requester string
}

// QueueAddEvent is emitted when one or more tracks are inserted into a Queue.
pub struct QueueAddEvent {
pub:
	guild_id string
	tracks   []QueueTrack
	position int
}

// QueueRemoveEvent is emitted when a track is removed from a Queue.
pub struct QueueRemoveEvent {
pub:
	guild_id string
	track    QueueTrack
	index    int
}

// QueueClearEvent is emitted when upcoming tracks are cleared from a Queue.
pub struct QueueClearEvent {
pub:
	guild_id string
	removed  int
}

// QueueShuffleEvent is emitted when upcoming tracks in a Queue are shuffled.
pub struct QueueShuffleEvent {
pub:
	guild_id string
	size     int
}

// QueueLoopEvent is emitted when a Queue's LoopMode changes.
pub struct QueueLoopEvent {
pub:
	guild_id string
	mode     LoopMode
}

// QueueEmptyEvent is emitted when a Queue advances and no tracks remain to play.
pub struct QueueEmptyEvent {
pub:
	guild_id string
	previous ?QueueTrack
}

// QueueNextEvent is emitted when a Queue transitions to a new current track.
pub struct QueueNextEvent {
pub:
	guild_id string
	previous ?QueueTrack
	current  QueueTrack
	looped   bool
}

// QueueEvents holds typed callback slices for queue lifecycle events.
pub struct QueueEvents {
pub mut:
	on_add     []fn (QueueAddEvent)
	on_remove  []fn (QueueRemoveEvent)
	on_clear   []fn (QueueClearEvent)
	on_shuffle []fn (QueueShuffleEvent)
	on_loop    []fn (QueueLoopEvent)
	on_empty   []fn (QueueEmptyEvent)
	on_next    []fn (QueueNextEvent)
}

// Queue manages upcoming tracks, playback history, loop mode, and events for a single guild.
@[heap]
pub struct Queue {
pub:
	guild_id string
pub mut:
	events QueueEvents
mut:
	current       ?QueueTrack
	tracks        []QueueTrack
	previous      []QueueTrack
	loop_mode     LoopMode = .off
	history_limit int      = default_queue_history_limit
	parent        &Node    = unsafe { nil }
	mutex         sync.RwMutex
}

// new_queue constructs an empty Queue scoped to guild_id.
pub fn new_queue(guild_id string) &Queue {
	return &Queue{
		guild_id: guild_id
	}
}

// on_add registers a handler invoked when tracks are added to this queue.
pub fn (mut q Queue) on_add(handler fn (QueueAddEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_add << handler
	q.mutex.unlock()
	return q
}

// on_remove registers a handler invoked when a track is removed from this queue.
pub fn (mut q Queue) on_remove(handler fn (QueueRemoveEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_remove << handler
	q.mutex.unlock()
	return q
}

// on_clear registers a handler invoked when upcoming tracks are cleared.
pub fn (mut q Queue) on_clear(handler fn (QueueClearEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_clear << handler
	q.mutex.unlock()
	return q
}

// on_shuffle registers a handler invoked when upcoming tracks are shuffled.
pub fn (mut q Queue) on_shuffle(handler fn (QueueShuffleEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_shuffle << handler
	q.mutex.unlock()
	return q
}

// on_loop registers a handler invoked when the queue loop mode changes.
pub fn (mut q Queue) on_loop(handler fn (QueueLoopEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_loop << handler
	q.mutex.unlock()
	return q
}

// on_empty registers a handler invoked when advancing leaves no track to play.
pub fn (mut q Queue) on_empty(handler fn (QueueEmptyEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_empty << handler
	q.mutex.unlock()
	return q
}

// on_next registers a handler invoked when the queue moves to the next track.
pub fn (mut q Queue) on_next(handler fn (QueueNextEvent)) &Queue {
	q.mutex.@lock()
	q.events.on_next << handler
	q.mutex.unlock()
	return q
}

// len returns the number of upcoming tracks waiting in the queue.
pub fn (mut q Queue) len() int {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	return q.tracks.len
}

// is_empty reports whether there are no upcoming tracks waiting in the queue.
pub fn (mut q Queue) is_empty() bool {
	return q.len() == 0
}

// get_current returns the currently active QueueTrack, or none if idle.
pub fn (mut q Queue) get_current() ?QueueTrack {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	return q.current
}

// list returns a snapshot copy of the upcoming tracks.
pub fn (mut q Queue) list() []QueueTrack {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	return q.tracks.clone()
}

// get_previous returns a snapshot copy of recently played tracks (oldest first).
pub fn (mut q Queue) get_previous() []QueueTrack {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	return q.previous.clone()
}

// has_previous reports whether there is at least one track in playback history to rewind to.
pub fn (mut q Queue) has_previous() bool {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	return q.previous.len > 0
}

// get_loop returns the active LoopMode for this queue.
pub fn (mut q Queue) get_loop() LoopMode {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	return q.loop_mode
}

// set_history_limit sets the maximum number of played tracks kept in history.
pub fn (mut q Queue) set_history_limit(limit int) {
	q.mutex.@lock()
	q.history_limit = if limit < 0 { 0 } else { limit }
	if q.history_limit == 0 {
		q.previous.clear()
	} else if q.previous.len > q.history_limit {
		q.previous = q.previous[q.previous.len - q.history_limit..].clone()
	}
	q.mutex.unlock()
}

// at returns the upcoming track at index, or none if out of bounds.
pub fn (mut q Queue) at(index int) ?QueueTrack {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	if index < 0 || index >= q.tracks.len {
		return none
	}
	return q.tracks[index]
}

// total_duration_ms returns the total duration in milliseconds of non-stream upcoming tracks.
pub fn (mut q Queue) total_duration_ms() i64 {
	q.mutex.rlock()
	defer {
		q.mutex.runlock()
	}
	mut total := i64(0)
	for qt in q.tracks {
		if !qt.track.info.is_stream && qt.track.info.length > 0 {
			total += qt.track.info.length
		}
	}
	return total
}

// set_current replaces the currently tracked item without emitting events.
pub fn (mut q Queue) set_current(track ?QueueTrack) {
	q.mutex.@lock()
	q.current = track
	q.mutex.unlock()
}

// add appends a track to the end of the queue and emits QueueAddEvent.
pub fn (mut q Queue) add(track Track, requester string) QueueTrack {
	qt := QueueTrack{
		track:     track
		requester: requester
	}
	q.mutex.@lock()
	pos := q.tracks.len
	q.tracks << qt
	handlers := q.events.on_add.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueAddEvent{
		guild_id: q.guild_id
		tracks:   [qt]
		position: pos
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_add(ev)
	}
	return qt
}

// add_many appends multiple tracks to the end of the queue and emits a single QueueAddEvent.
pub fn (mut q Queue) add_many(tracks []Track, requester string) []QueueTrack {
	if tracks.len == 0 {
		return []QueueTrack{}
	}
	mut added := []QueueTrack{cap: tracks.len}
	for t in tracks {
		added << QueueTrack{
			track:     t
			requester: requester
		}
	}
	q.mutex.@lock()
	pos := q.tracks.len
	q.tracks << added
	handlers := q.events.on_add.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueAddEvent{
		guild_id: q.guild_id
		tracks:   added.clone()
		position: pos
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_add(ev)
	}
	return added
}

// insert places a track at index (0 = play next) and emits QueueAddEvent.
pub fn (mut q Queue) insert(index int, track Track, requester string) !QueueTrack {
	qt := QueueTrack{
		track:     track
		requester: requester
	}
	q.mutex.@lock()
	if index < 0 || index > q.tracks.len {
		q.mutex.unlock()
		return error('QUEUE_INDEX_OUT_OF_RANGE')
	}
	q.tracks.insert(index, qt)
	handlers := q.events.on_add.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueAddEvent{
		guild_id: q.guild_id
		tracks:   [qt]
		position: index
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_add(ev)
	}
	return qt
}

// remove deletes and returns the upcoming track at index, emitting QueueRemoveEvent.
pub fn (mut q Queue) remove(index int) !QueueTrack {
	q.mutex.@lock()
	if index < 0 || index >= q.tracks.len {
		q.mutex.unlock()
		return error('QUEUE_INDEX_OUT_OF_RANGE')
	}
	removed := q.tracks[index]
	q.tracks.delete(index)
	handlers := q.events.on_remove.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueRemoveEvent{
		guild_id: q.guild_id
		track:    removed
		index:    index
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_remove(ev)
	}
	return removed
}

// move repositions an upcoming track from index `from` to index `to`.
pub fn (mut q Queue) move(from int, to int) ! {
	q.mutex.@lock()
	defer {
		q.mutex.unlock()
	}
	if from < 0 || from >= q.tracks.len || to < 0 || to >= q.tracks.len {
		return error('QUEUE_INDEX_OUT_OF_RANGE')
	}
	if from == to {
		return
	}
	item := q.tracks[from]
	q.tracks.delete(from)
	q.tracks.insert(to, item)
}

// clear removes all upcoming tracks (without touching current or history) and emits QueueClearEvent.
pub fn (mut q Queue) clear() int {
	q.mutex.@lock()
	removed := q.tracks.len
	q.tracks.clear()
	handlers := q.events.on_clear.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueClearEvent{
		guild_id: q.guild_id
		removed:  removed
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_clear(ev)
	}
	return removed
}

// shuffle randomly reorders upcoming tracks using Fisher-Yates and emits QueueShuffleEvent.
pub fn (mut q Queue) shuffle() {
	q.mutex.@lock()
	n := q.tracks.len
	for i := n - 1; i > 0; i-- {
		j := rand.intn(i + 1) or { 0 }
		tmp := q.tracks[i]
		q.tracks[i] = q.tracks[j]
		q.tracks[j] = tmp
	}
	handlers := q.events.on_shuffle.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueShuffleEvent{
		guild_id: q.guild_id
		size:     n
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_shuffle(ev)
	}
}

// set_loop updates the queue loop mode and emits QueueLoopEvent.
pub fn (mut q Queue) set_loop(mode LoopMode) {
	q.mutex.@lock()
	q.loop_mode = mode
	handlers := q.events.on_loop.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueLoopEvent{
		guild_id: q.guild_id
		mode:     mode
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_loop(ev)
	}
}

fn (mut q Queue) push_history(item QueueTrack) {
	if q.history_limit <= 0 {
		return
	}
	q.previous << item
	if q.previous.len > q.history_limit {
		q.previous.delete(0)
	}
}

// next advances the queue according to loop_mode and emits QueueNextEvent or QueueEmptyEvent.
pub fn (mut q Queue) next() ?QueueTrack {
	q.mutex.@lock()
	prev := q.current
	mode := q.loop_mode
	if mode == .track {
		if cur := prev {
			handlers := q.events.on_next.clone()
			mut parent := q.parent
			q.mutex.unlock()

			ev := QueueNextEvent{
				guild_id: q.guild_id
				previous: prev
				current:  cur
				looped:   true
			}
			for handler in handlers {
				handler(ev)
			}
			if !isnil(parent) {
				parent.emit_queue_next(ev)
			}
			return cur
		}
	}

	mut looped := false
	if cur := prev {
		q.push_history(cur)
		if mode == .queue {
			q.tracks << cur
			looped = true
		}
	}

	if q.tracks.len == 0 {
		q.current = none
		handlers := q.events.on_empty.clone()
		mut parent := q.parent
		q.mutex.unlock()

		ev := QueueEmptyEvent{
			guild_id: q.guild_id
			previous: prev
		}
		for handler in handlers {
			handler(ev)
		}
		if !isnil(parent) {
			parent.emit_queue_empty(ev)
		}
		return none
	}

	next_track := q.tracks[0]
	q.tracks.delete(0)
	q.current = next_track
	handlers := q.events.on_next.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueNextEvent{
		guild_id: q.guild_id
		previous: prev
		current:  next_track
		looped:   looped
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_next(ev)
	}
	return next_track
}

// back steps to the most recent track in history, pushing current to the front of upcoming tracks.
pub fn (mut q Queue) back() ?QueueTrack {
	q.mutex.@lock()
	if q.previous.len == 0 {
		q.mutex.unlock()
		return none
	}
	prev := q.current
	last := q.previous.pop()
	if cur := prev {
		q.tracks.insert(0, cur)
	}
	q.current = last
	handlers := q.events.on_next.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueNextEvent{
		guild_id: q.guild_id
		previous: prev
		current:  last
		looped:   false
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_next(ev)
	}
	return last
}

// skip_to jumps directly to the upcoming track at index, recording skipped tracks in history.
pub fn (mut q Queue) skip_to(index int) !QueueTrack {
	q.mutex.@lock()
	if index < 0 || index >= q.tracks.len {
		q.mutex.unlock()
		return error('QUEUE_INDEX_OUT_OF_RANGE')
	}
	prev := q.current
	if cur := prev {
		q.push_history(cur)
	}
	for i := 0; i < index; i++ {
		q.push_history(q.tracks[i])
	}
	target := q.tracks[index]
	q.tracks = q.tracks[index + 1..].clone()
	q.current = target
	handlers := q.events.on_next.clone()
	mut parent := q.parent
	q.mutex.unlock()

	ev := QueueNextEvent{
		guild_id: q.guild_id
		previous: prev
		current:  target
		looped:   false
	}
	for handler in handlers {
		handler(ev)
	}
	if !isnil(parent) {
		parent.emit_queue_next(ev)
	}
	return target
}

// reset clears current, upcoming tracks, and playback history without emitting events.
pub fn (mut q Queue) reset() {
	q.mutex.@lock()
	q.current = none
	q.tracks.clear()
	q.previous.clear()
	q.mutex.unlock()
}
