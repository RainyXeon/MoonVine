module dave

fn test_protocol_version_and_session_init() {
	ver := C.daveMaxSupportedProtocolVersion()
	assert ver >= 1

	mut session := new_session()!
	defer {
		session.destroy()
	}

	session.init(ver, 123456789012345678, '987654321098765432')
	assert C.daveSessionGetProtocolVersion(session.ptr) == ver

	kp := session.get_marshalled_key_package()
	assert kp.len > 0
}

fn test_passthrough_opus_frame() {
	mut enc := new_encryptor()
	mut dec := new_decryptor()
	defer {
		enc.destroy()
		dec.destroy()
	}

	C.daveEncryptorSetPassthroughMode(enc.ptr, true)
	C.daveDecryptorTransitionToPassthroughMode(dec.ptr, true)

	ssrc := u32(42069)
	enc.assign_ssrc(ssrc, .opus)

	// Simulated 20ms Opus TOC + payload
	fake_opus := [u8(0xf8), 0xff, 0xfe, 0x11, 0x22, 0x33, 0x44]
	max_enc := C.daveEncryptorGetMaxCiphertextByteSize(enc.ptr, .audio, uint(fake_opus.len))
	mut enc_buf := []u8{len: int(max_enc)}

	enc_len := enc.encrypt(.audio, ssrc, fake_opus, mut enc_buf)!
	assert enc_len == fake_opus.len

	max_dec := C.daveDecryptorGetMaxPlaintextByteSize(dec.ptr, .audio, uint(enc_len))
	mut dec_buf := []u8{len: int(max_dec)}

	dec_len := dec.decrypt(.audio, enc_buf[..enc_len], mut dec_buf)!
	assert dec_buf[..dec_len] == fake_opus
}
