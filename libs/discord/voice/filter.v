module voice

import libs.ffmpeg.libavfilter
import libs.ffmpeg.libavutil
import sync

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

pub fn (mut s AudioFilterState) set_active_graph(descr string, ok bool) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.active_descr = descr
	s.active_ok = ok
}

pub fn (mut s AudioFilterState) filter_status() (string, bool) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	return s.active_descr, s.active_ok
}

pub fn new_audio_filter_state() &AudioFilterState {
	return &AudioFilterState{}
}

pub fn (mut s AudioFilterState) set_volume(expr string) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.volume = expr
	s.vol_dirty = true
}

pub fn (mut s AudioFilterState) set_eq(expr string) {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.eq_expr = expr
	s.eq_dirty = true
}

pub fn (mut s AudioFilterState) clear_eq() {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.eq_expr = ''
	s.eq_dirty = true
}

pub fn (mut s AudioFilterState) clear_filters() {
	s.mtx.@lock()
	defer { s.mtx.unlock() }
	s.volume = '1.0'
	s.eq_expr = ''
	s.vol_dirty = true
	s.eq_dirty = true
}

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

pub fn build_voice_filter_descr(vol_expr string, eq_expr string) string {
	vol := if vol_expr.trim_space() == '' { '1.0' } else { vol_expr.trim_space() }
	eq := eq_expr.trim_space()
	mut parts := ['volume=${vol}']
	if eq != '' {
		parts << eq
	}
	return parts.join(',')
}

fn new_voice_filter_graph(in_rate int, in_fmt libavutil.AVSampleFormat, in_ch int, filter_descr string) !libavfilter.AudioFilterGraph {
	mut fg := libavfilter.new_audio_filter_graph(
		in_sample_rate:  in_rate
		in_sample_fmt:   in_fmt
		in_channels:     in_ch
		out_sample_rate: 48000
		out_sample_fmt:  .s16
		out_channels:    2
		filter_descr:    filter_descr
	)!
	fg.set_output_frame_size(960)
	return fg
}
