module libavcodec

// version returns the packed libavcodec library version number.
pub fn version() u32 {
	return C.avcodec_version()
}

// configuration returns the compile-time build configuration string for libavcodec.
pub fn configuration() string {
	ptr := C.avcodec_configuration()
	if ptr == unsafe { nil } {
		return ''
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// codec_id_name returns the canonical name for codec ID id, or "unknown" if unavailable.
pub fn codec_id_name(id AVCodecID) string {
	ptr := C.avcodec_get_name(id)
	if ptr == unsafe { nil } {
		return 'unknown'
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// codec_name returns the registered name of codec, or "unknown" if unavailable.
pub fn codec_name(codec &C.AVCodec) string {
	ptr := C.vff_codec_name(codec)
	if ptr == unsafe { nil } {
		return 'unknown'
	}
	return unsafe { cstring_to_vstring(ptr) }
}

// find_decoder looks up a decoder registered for codec ID id.
pub fn find_decoder(id AVCodecID) ?&C.AVCodec {
	codec := C.avcodec_find_decoder(id)
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

// find_decoder_by_name looks up a decoder by its registered FFmpeg name.
pub fn find_decoder_by_name(name string) ?&C.AVCodec {
	codec := C.avcodec_find_decoder_by_name(&char(name.str))
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

// find_encoder looks up an encoder registered for codec ID id.
pub fn find_encoder(id AVCodecID) ?&C.AVCodec {
	codec := C.avcodec_find_encoder(id)
	if codec == unsafe { nil } {
		return none
	}
	return codec
}

// find_encoder_by_name looks up an encoder by its registered FFmpeg name.
pub fn find_encoder_by_name(name string) ?&C.AVCodec {
	codec := C.avcodec_find_encoder_by_name(&char(name.str))
	if codec == unsafe { nil } {
		return none
	}
	return codec
}
