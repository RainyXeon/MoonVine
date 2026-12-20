module libavutil

// ChannelLayout wraps FFmpeg's AVChannelLayout descriptor.
pub struct ChannelLayout {
pub mut:
	raw C.AVChannelLayout
}

// channel_layout_default returns the default channel layout for nb_channels.
pub fn channel_layout_default(nb_channels i32) ChannelLayout {
	mut layout := C.AVChannelLayout{}
	C.av_channel_layout_default(&layout, nb_channels)
	return ChannelLayout{
		raw: layout
	}
}

// channel_layout_from_mask constructs a channel layout from an FFmpeg channel bitmask.
pub fn channel_layout_from_mask(mask u64) !ChannelLayout {
	mut layout := C.AVChannelLayout{}
	res := C.av_channel_layout_from_mask(&layout, mask)
	check_err(res, 'av_channel_layout_from_mask')!
	return ChannelLayout{
		raw: layout
	}
}

// channel_layout_from_string parses a textual channel layout description (for example "stereo" or "5.1").
pub fn channel_layout_from_string(desc string) !ChannelLayout {
	mut layout := C.AVChannelLayout{}
	res := C.av_channel_layout_from_string(&layout, &char(desc.str))
	check_err(res, 'av_channel_layout_from_string')!
	return ChannelLayout{
		raw: layout
	}
}

// describe formats the channel layout into a human-readable string, or empty on error.
pub fn (c &ChannelLayout) describe() string {
	mut buf := [64]char{}
	res := C.av_channel_layout_describe(&c.raw, &buf[0], 64)
	if res < 0 {
		return ''
	}
	return unsafe { cstring_to_vstring(&buf[0]) }
}

// is_valid reports whether the channel layout passes FFmpeg validation.
pub fn (c &ChannelLayout) is_valid() bool {
	return C.av_channel_layout_check(&c.raw) != 0
}

// equals reports whether this channel layout is equivalent to other.
pub fn (c &ChannelLayout) equals(other &ChannelLayout) bool {
	return C.av_channel_layout_compare(&c.raw, &other.raw) == 0
}

// uninit releases any allocated data inside the underlying AVChannelLayout.
pub fn (mut c ChannelLayout) uninit() {
	C.av_channel_layout_uninit(&c.raw)
}
