module dave

// Decryptor wraps a libdave frame decryptor for inbound media streams.
pub struct Decryptor {
mut:
	ptr &C.DAVEDecryptor
}

// new_decryptor allocates a new libdave frame decryptor handle.
pub fn new_decryptor() Decryptor {
	return Decryptor{
		ptr: C.daveDecryptorCreate()
	}
}

// transition_to_key_ratchet transitions the decryptor to a new sender key ratchet.
pub fn (mut d Decryptor) transition_to_key_ratchet(ratchet &C.DAVEKeyRatchet) {
	C.daveDecryptorTransitionToKeyRatchet(d.ptr, ratchet)
}

// decrypt writes plaintext into dst (must be >= max plaintext size) and returns the number of bytes written.
pub fn (mut d Decryptor) decrypt(media_type MediaType, encrypted []u8, mut dst []u8) !int {
	mut written := uint(0)
	res := C.daveDecryptorDecrypt(d.ptr, media_type, encrypted.data, uint(encrypted.len),
		dst.data, uint(dst.len), &written)
	if res != .success {
		return error('dave: decrypt failed (${res})')
	}
	return int(written)
}

// destroy frees the underlying libdave decryptor handle if it is still allocated.
pub fn (mut d Decryptor) destroy() {
	if !isnil(d.ptr) {
		C.daveDecryptorDestroy(d.ptr)
		d.ptr = unsafe { nil }
	}
}
