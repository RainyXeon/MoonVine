module dave

// Encryptor wraps a libdave frame encryptor for outbound media streams.
pub struct Encryptor {
mut:
	ptr &C.DAVEEncryptor
}

// new_encryptor allocates a new libdave frame encryptor handle.
pub fn new_encryptor() Encryptor {
	return Encryptor{
		ptr: C.daveEncryptorCreate()
	}
}

// set_key_ratchet installs ratchet on the encryptor, transferring ownership of the C.DAVEKeyRatchet pointer.
pub fn (mut e Encryptor) set_key_ratchet(ratchet &C.DAVEKeyRatchet) {
	C.daveEncryptorSetKeyRatchet(e.ptr, ratchet)
}

// assign_ssrc associates an SSRC with the media codec used for outbound encryption.
pub fn (mut e Encryptor) assign_ssrc(ssrc u32, codec Codec) {
	C.daveEncryptorAssignSsrcToCodec(e.ptr, ssrc, codec)
}

// encrypt writes ciphertext into dst (must be >= max ciphertext size) and returns the number of bytes written.
pub fn (mut e Encryptor) encrypt(media_type MediaType, ssrc u32, frame []u8, mut dst []u8) !int {
	mut written := uint(0)
	rc := C.daveEncryptorEncrypt(e.ptr, media_type, ssrc, frame.data, uint(frame.len),
		dst.data, uint(dst.len), &written)
	if rc != 0 {
		return error('dave: encrypt failed with code ${rc}')
	}
	return int(written)
}

// destroy frees the underlying libdave encryptor handle if it is still allocated.
pub fn (mut e Encryptor) destroy() {
	if !isnil(e.ptr) {
		C.daveEncryptorDestroy(e.ptr)
		e.ptr = unsafe { nil }
	}
}
