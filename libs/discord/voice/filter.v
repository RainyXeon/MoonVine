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
// When replace is false (default), it merges expr into the existing eq_expr.
// When replace is true, it explicitly replaces eq_expr with expr.
pub fn (mut s AudioFilterState) set_eq(expr string, replace bool) {
	trimmed := expr.trim_space()
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	if replace || s.eq_expr.trim_space() == '' {
		s.eq_expr = trimmed
	} else if trimmed != '' {
		s.eq_expr = merge_filter_exprs(s.eq_expr, trimmed)
	}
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
	vol := vol_expr.trim_space()
	eq := eq_expr.trim_space()
	mut parts := []string{}
	if vol != '' && vol != '1.0' {
		parts << 'volume=${vol}'
	}
	if eq != '' {
		parts << eq
	}
	if parts.len == 0 {
		return 'anull'
	}
	return parts.join(',')
}

// split_filter_chain splits an FFmpeg filtergraph string on top-level commas.
pub fn split_filter_chain(chain string) []string {
	mut parts := []string{}
	mut start := 0
	mut depth := 0
	mut in_quotes := false
	mut quote_ch := u8(0)

	for i := 0; i < chain.len; i++ {
		ch := chain[i]
		if in_quotes {
			if ch == quote_ch && (i == 0 || chain[i - 1] != `\\`) {
				in_quotes = false
			}
			continue
		}
		if ch == `'` || ch == `"` {
			in_quotes = true
			quote_ch = ch
			continue
		}
		if ch == `(` {
			depth++
		} else if ch == `)` && depth > 0 {
			depth--
		} else if ch == `,` && depth == 0 {
			seg := chain[start..i].trim_space()
			if seg != '' {
				parts << seg
			}
			start = i + 1
		}
	}
	tail := chain[start..].trim_space()
	if tail != '' {
		parts << tail
	}
	return parts
}

fn filter_stage_name(expr string) string {
	trimmed := expr.trim_space()
	if trimmed == '' {
		return ''
	}
	eq_idx := trimmed.index('=') or { return trimmed }
	colon_idx := trimmed.index(':') or { -1 }
	if colon_idx >= 0 && colon_idx < eq_idx {
		return trimmed[..colon_idx].trim_space()
	}
	return trimmed[..eq_idx].trim_space()
}

// merge_filter_exprs merges target stages into base, replacing matching stage names in-place.
pub fn merge_filter_exprs(base string, target string) string {
	tgt := target.trim_space()
	if tgt == '' {
		return base.trim_space()
	}
	mut stages := split_filter_chain(base)
	tgt_stages := split_filter_chain(tgt)

	for t_stage in tgt_stages {
		t_name := filter_stage_name(t_stage)
		if t_name == '' {
			continue
		}
		mut replaced := false
		for i, s in stages {
			if filter_stage_name(s) == t_name {
				stages[i] = t_stage
				replaced = true
				break
			}
		}
		if !replaced {
			stages << t_stage
		}
	}
	return stages.join(',')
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

// set_eq queues a live EQ filter expression on the connection (merged by default, or replaced when replace=true).
pub fn (mut conn VoiceConnection) set_eq(expr string, replace bool) {
	mut ctrl := conn.ensure_filter_ctrl()
	ctrl.set_eq(expr, replace)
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
