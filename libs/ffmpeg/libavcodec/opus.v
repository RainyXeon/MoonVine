module libavcodec

import libs.ffmpeg.libavutil

// new_opus_encoder creates and opens a 48 kHz stereo libopus encoder (960 samples = 20 ms Discord voice frame).
pub fn new_opus_encoder(bit_rate i64) !CodecContext {
	encoder := find_encoder_by_name('libopus') or {
		find_encoder(.opus) or { return error('no opus encoder found in libavcodec') }
	}
	mut ctx := new_codec_context(encoder)!
	setup_res := C.vff_codec_ctx_setup_audio_encoder(ctx.ptr, .s16, 48000, 2, bit_rate)
	libavutil.check_err(setup_res, 'vff_codec_ctx_setup_audio_encoder') or {
		ctx.free()
		return err
	}
	ctx.open(encoder) or {
		ctx.free()
		return err
	}
	return ctx
}

// new_opus_decoder_from creates and opens a 48 kHz stereo libopus decoder using extradata copied from enc.
pub fn new_opus_decoder_from(enc &CodecContext) !CodecContext {
	decoder, mut ctx := create_opus_decoder()!
	ctx.copy_extradata_from(enc) or {
		ctx.free()
		return err
	}
	ctx.open(decoder) or {
		ctx.free()
		return err
	}
	return ctx
}

// new_opus_decoder creates and opens a 48 kHz stereo libopus decoder.
pub fn new_opus_decoder() !CodecContext {
	decoder, mut ctx := create_opus_decoder()!
	ctx.open(decoder) or {
		ctx.free()
		return err
	}
	return ctx
}

fn create_opus_decoder() !(&C.AVCodec, CodecContext) {
	decoder := find_decoder_by_name('libopus') or {
		find_decoder(.opus) or { return error('no opus decoder found in libavcodec') }
	}
	mut ctx := new_codec_context(decoder)!
	setup_res := C.vff_codec_ctx_setup_audio_decoder(ctx.ptr, .s16, 48000, 2)
	libavutil.check_err(setup_res, 'vff_codec_ctx_setup_audio_decoder') or {
		ctx.free()
		return err
	}
	return decoder, ctx
}
