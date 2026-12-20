module libavfilter

import libs.ffmpeg.libavutil

// version returns the packed libavfilter library version number.
pub fn version() u32 {
	return C.avfilter_version()
}

// configuration returns the compile-time build configuration string for libavfilter.
pub fn configuration() string {
	ptr := C.avfilter_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// has_filter reports whether a filter with the given name is registered in libavfilter.
pub fn has_filter(name string) bool {
	return C.avfilter_get_by_name(&char(name.str)) != unsafe { nil }
}

// AudioFilterConfig describes the input/output formats and filtergraph expression for an audio filter graph.
pub struct AudioFilterConfig {
pub:
	in_sample_rate  int
	in_sample_fmt   libavutil.AVSampleFormat
	in_channels     int
	out_sample_rate int
	out_sample_fmt  libavutil.AVSampleFormat
	out_channels    int
	filter_descr    string
}

// AudioFilterGraph wraps an initialized FFmpeg audio AVFilterGraph along with its buffer source and sink.
pub struct AudioFilterGraph {
pub mut:
	graph &C.AVFilterGraph   = unsafe { nil }
	src   &C.AVFilterContext = unsafe { nil }
	sink  &C.AVFilterContext = unsafe { nil }
}

// new_audio_filter_graph builds and configures an audio filter graph matching cfg.
pub fn new_audio_filter_graph(cfg AudioFilterConfig) !AudioFilterGraph {
	mut g := &C.AVFilterGraph(unsafe { nil })
	mut src := &C.AVFilterContext(unsafe { nil })
	mut sink := &C.AVFilterContext(unsafe { nil })

	res := C.vff_filter_build_audio_graph(&g, &src, &sink, i32(cfg.in_sample_rate), cfg.in_sample_fmt,
		i32(cfg.in_channels), i32(cfg.out_sample_rate), cfg.out_sample_fmt, i32(cfg.out_channels),
		&char(cfg.filter_descr.str))
	libavutil.check_err(res, 'vff_filter_build_audio_graph')!

	return AudioFilterGraph{
		graph: g
		src:   src
		sink:  sink
	}
}

// set_output_frame_size forces abuffersink to emit fixed-size frames (e.g. 960 for Opus).
pub fn (mut fg AudioFilterGraph) set_output_frame_size(frame_size int) {
	if fg.sink != unsafe { nil } && frame_size > 0 {
		C.av_buffersink_set_frame_size(fg.sink, u32(frame_size))
	}
}

// push_frame feeds an audio frame into abuffer while keeping a reference so the caller retains ownership.
pub fn (mut fg AudioFilterGraph) push_frame(frame &libavutil.Frame) ! {
	res := C.av_buffersrc_add_frame_flags(fg.src, frame.ptr, av_buffersrc_flag_keep_ref)
	libavutil.check_err(res, 'av_buffersrc_add_frame_flags')!
}

// flush signals EOF into abuffer to drain any delayed samples (e.g., from atempo/FIR filters).
pub fn (mut fg AudioFilterGraph) flush() ! {
	res := C.av_buffersrc_add_frame_flags(fg.src, unsafe { nil }, 0)
	libavutil.check_err(res, 'av_buffersrc_add_frame_flags (flush)')!
}

// pull_frame reads the next filtered frame from abuffersink. Returns false on EAGAIN or EOF.
pub fn (mut fg AudioFilterGraph) pull_frame(mut out_frame libavutil.Frame) !bool {
	out_frame.unref()
	res := C.av_buffersink_get_frame(fg.sink, out_frame.ptr)
	if res == 0 {
		return true
	}
	if res == averror_eagain || res == averror_eof {
		return false
	}
	libavutil.check_err(res, 'av_buffersink_get_frame')!
	return false
}

// pull_samples reads exactly nb_samples from abuffersink. Returns false on EAGAIN or EOF.
pub fn (mut fg AudioFilterGraph) pull_samples(mut out_frame libavutil.Frame, nb_samples int) !bool {
	out_frame.unref()
	res := C.av_buffersink_get_samples(fg.sink, out_frame.ptr, i32(nb_samples))
	if res == 0 {
		return true
	}
	if res == averror_eagain || res == averror_eof {
		return false
	}
	libavutil.check_err(res, 'av_buffersink_get_samples')!
	return false
}

// send_command sends a runtime filter command (e.g. target="Parsed_volume_0", cmd="volume", arg="0.5").
pub fn (mut fg AudioFilterGraph) send_command(target string, cmd string, arg string) ! {
	res := C.vff_filter_send_command(fg.graph, &char(target.str), &char(cmd.str), &char(arg.str))
	libavutil.check_err(res, 'avfilter_graph_send_command')!
}

// free releases the underlying AVFilterGraph and clears graph, src, and sink pointers.
pub fn (mut fg AudioFilterGraph) free() {
	if fg.graph != unsafe { nil } {
		C.avfilter_graph_free(&fg.graph)
		fg.graph = unsafe { nil }
		fg.src = unsafe { nil }
		fg.sink = unsafe { nil }
	}
}
