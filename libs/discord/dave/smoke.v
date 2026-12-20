module dave

// run_smoke_test exercises session initialization, key package generation, and passthrough encrypt/decrypt.
pub fn run_smoke_test() ! {
	silence_logs()
	println('[dave:smoke] 1/6 Querying max supported protocol version...')
	ver := C.daveMaxSupportedProtocolVersion()
	println('[dave:smoke]     -> max_protocol_version = ${ver}')
	if ver < 1 {
		return error('dave smoke: expected protocol version >= 1, got ${ver}')
	}

	println('[dave:smoke] 2/6 Creating and initializing MLS session...')
	mut session := new_session()!
	defer {
		println('[dave:smoke]     -> destroying MLS session')
		session.destroy()
	}

	channel_id := u64(123456789012345678)
	self_user_id := '987654321098765432'
	session.init(ver, channel_id, self_user_id)

	active_ver := C.daveSessionGetProtocolVersion(session.ptr)
	println('[dave:smoke]     -> active_protocol_version = ${active_ver} (channel=${channel_id}, user=${self_user_id})')
	if active_ver != ver {
		return error('dave smoke: protocol version mismatch (expected ${ver}, got ${active_ver})')
	}

	println('[dave:smoke] 3/6 Generating marshalled MLS KeyPackage...')
	kp := session.get_marshalled_key_package()
	println('[dave:smoke]     -> key_package_len = ${kp.len} bytes')
	if kp.len == 0 {
		return error('dave smoke: generated empty KeyPackage')
	}

	println('[dave:smoke] 4/6 Creating Encryptor & Decryptor in passthrough mode...')
	mut enc := new_encryptor()
	mut dec := new_decryptor()
	defer {
		println('[dave:smoke]     -> destroying Encryptor & Decryptor')
		enc.destroy()
		dec.destroy()
	}

	C.daveEncryptorSetPassthroughMode(enc.ptr, true)
	C.daveDecryptorTransitionToPassthroughMode(dec.ptr, true)

	ssrc := u32(42069)
	enc.assign_ssrc(ssrc, .opus)
	println('[dave:smoke]     -> assigned SSRC ${ssrc} to .opus')

	println('[dave:smoke] 5/6 Encrypting simulated 20ms Opus frame...')
	fake_opus := [u8(0xf8), 0xff, 0xfe, 0x11, 0x22, 0x33, 0x44]
	max_enc := C.daveEncryptorGetMaxCiphertextByteSize(enc.ptr, .audio, uint(fake_opus.len))
	mut enc_buf := []u8{len: int(max_enc)}

	enc_len := enc.encrypt(.audio, ssrc, fake_opus, mut enc_buf)!
	println('[dave:smoke]     -> plaintext=${fake_opus.len}B, max_cipher=${max_enc}B, written=${enc_len}B')
	if enc_len != fake_opus.len {
		return error('dave smoke: passthrough ciphertext length mismatch (${enc_len} != ${fake_opus.len})')
	}

	println('[dave:smoke] 6/6 Decrypting frame and verifying payload...')
	max_dec := C.daveDecryptorGetMaxPlaintextByteSize(dec.ptr, .audio, uint(enc_len))
	mut dec_buf := []u8{len: int(max_dec)}

	dec_len := dec.decrypt(.audio, enc_buf[..enc_len], mut dec_buf)!
	println('[dave:smoke]     -> decrypted=${dec_len}B, bytes=${dec_buf[..dec_len].hex()}')
	if dec_buf[..dec_len] != fake_opus {
		return error('dave smoke: decrypted bytes mismatch (got ${dec_buf[..dec_len].hex()}, expected ${fake_opus.hex()})')
	}

	println('[dave:smoke] ALL CHECKS PASSED')
}
