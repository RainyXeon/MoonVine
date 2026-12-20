module voice

import libs.ffmpeg.libavfilter
import libs.ffmpeg.libavutil
import sync

// AudioFilterState stores thread-safe pending and active FFmpeg audio filter settings for a stream.
pub struct AudioFilterState {
mut:
	mtx          sync.Mutex
	volume       string = '1.0'
	eq_expr      string
	vol_dirty    bool
	eq_dirty     bool
	active_descr string
	active_ok    bool
}

// new_audio_filter_state creates a new AudioFilterState initialized with default volume (1.0) and no EQ filter.
pub fn new_audio_filter_state() &AudioFilterState {
	return &AudioFilterState{}
}

// set_active_graph records the last filter graph description attempted and whether it initialized successfully.
pub fn (mut s AudioFilterState) set_active_graph(descr string, ok bool) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.active_descr = descr
	s.active_ok = ok
}

// filter_status returns the last attempted filter graph description and whether it is currently active.
pub fn (mut s AudioFilterState) filter_status() (string, bool) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	return s.active_descr, s.active_ok
}

// set_volume queues an FFmpeg volume filter expression (for example "0.5" or "-3dB").
pub fn (mut s AudioFilterState) set_volume(expr string) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.volume = expr
	s.vol_dirty = true
}

// set_eq queues an FFmpeg equalizer filter expression to append after volume.
pub fn (mut s AudioFilterState) set_eq(expr string) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.eq_expr = expr
	s.eq_dirty = true
}

// clear_eq clears the queued EQ filter expression without changing volume.
pub fn (mut s AudioFilterState) clear_eq() {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.eq_expr = ''
	s.eq_dirty = true
}

// clear_filters resets volume to "1.0" and clears the EQ filter expression.
pub fn (mut s AudioFilterState) clear_filters() {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.volume = '1.0'
	s.eq_expr = ''
	s.vol_dirty = true
	s.eq_dirty = true
}

// take_pending atomically reads and clears the dirty flags, returning (vol_dirty, volume, eq_dirty, eq_expr).
pub fn (mut s AudioFilterState) take_pending() (bool, string, bool, string) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	vd := s.vol_dirty
	eqd := s.eq_dirty
	v := s.volume
	eq := s.eq_expr
	s.vol_dirty = false
	s.eq_dirty = false
	return vd, v, eqd, eq
}

// build_voice_filter_descr combines volume and optional EQ expressions into an FFmpeg filtergraph string.
pub fn build_voice_filter_descr(vol_expr string, eq_expr string) string {
	vol := if vol_expr.trim_space() == '' { '1.0' } else { vol_expr.trim_space() }
	eq := eq_expr.trim_space()
	mut parts := ['volume=${vol}']
	if eq != '' {
		parts << eq
	}
	return parts.join(',')
}

fn (mut conn VoiceConnection) ensure_filter_ctrl() &AudioFilterState {
	if conn.filter_ctrl == unsafe { nil } {
		conn.filter_ctrl = new_audio_filter_state()
	}
	return conn.filter_ctrl
}

// set_volume queues a live volume filter expression on the connection.
pub fn (mut conn VoiceConnection) set_volume(expr string) {
	mut ctrl := conn.ensure_filter_ctrl()
	ctrl.set_volume(expr)
}

// set_eq queues a live EQ filter expression on the connection.
pub fn (mut conn VoiceConnection) set_eq(expr string) {
	mut ctrl := conn.ensure_filter_ctrl()
	ctrl.set_eq(expr)
}

// clear_eq clears the active or queued EQ filter while preserving volume.
pub fn (mut conn VoiceConnection) clear_eq() {
	mut ctrl := conn.ensure_filter_ctrl()
	ctrl.clear_eq()
}

// clear_filters resets volume to "1.0" and removes any EQ filter.
pub fn (mut conn VoiceConnection) clear_filters() {
	mut ctrl := conn.ensure_filter_ctrl()
	ctrl.clear_filters()
}

// active_filter_descr returns the current filter graph description and whether avfilter is active.
pub fn (mut conn VoiceConnection) active_filter_descr() (string, bool) {
	if conn.filter_ctrl == unsafe { nil } {
		return '', false
	}
	return conn.filter_ctrl.filter_status()
}

fn new_voice_filter_graph(in_rate int, in_fmt libavutil.AVSampleFormat, in_ch int, filter_descr string) !libavfilter.AudioFilterGraph {
	mut fg := libavfilter.new_audio_filter_graph(
		in_sample_rate:  in_rate
		in_sample_fmt:   in_fmt
		in_channels:     in_ch
		out_sample_rate: opus_sample_rate
		out_sample_fmt:  .s16
		out_channels:    opus_channels
		filter_descr:    filter_descr
	)!
	fg.set_output_frame_size(opus_frame_samples)
	return fg
}
