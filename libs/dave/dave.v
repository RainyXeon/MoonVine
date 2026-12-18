module dave

pub struct Session {
mut:
	ptr              &C.DAVESession
	recognized_users []string
}

fn noop_log_sink(_severity LoggingSeverity, _file &char, _line i32, _message &char) {}

pub fn silence_logs() {
	C.daveSetLogSinkCallback(noop_log_sink)
}

pub fn set_log_sink(callback DAVELogSinkCallback) {
	C.daveSetLogSinkCallback(callback)
}

pub fn new_session() !Session {
	ptr := C.daveSessionCreate(unsafe { nil }, unsafe { nil }, unsafe { nil }, unsafe { nil })
	if isnil(ptr) {
		return error('dave: failed to create MLS session')
	}
	return Session{
		ptr: ptr
	}
}

pub fn (mut s Session) init(version u16, channel_id u64, self_user_id string) {
	s.recognized_users = [self_user_id]
	C.daveSessionInit(s.ptr, version, channel_id, &char(self_user_id.str))
}

pub fn (mut s Session) add_recognized_user(user_id string) {
	if user_id != '' && user_id !in s.recognized_users {
		s.recognized_users << user_id
		C.daveSessionAddRecognizedUser(s.ptr, &char(user_id.str))
	}
}

pub fn (mut s Session) remove_recognized_user(user_id string) {
	if user_id in s.recognized_users {
		s.recognized_users = s.recognized_users.filter(it != user_id)
		C.daveSessionRemoveRecognizedUser(s.ptr, &char(user_id.str))
	}
}

pub fn (s &Session) get_marshalled_key_package() []u8 {
	mut raw_ptr := &u8(unsafe { nil })
	mut len := uint(0)
	C.daveSessionGetMarshalledKeyPackage(s.ptr, &raw_ptr, &len)
	if isnil(raw_ptr) || len == 0 {
		return []u8{}
	}
	defer {
		C.daveFree(raw_ptr)
	}
	mut out := []u8{len: int(len)}
	unsafe {
		vmemcpy(out.data, raw_ptr, int(len))
	}
	return out
}

pub fn (s &Session) get_key_ratchet(user_id string) &C.DAVEKeyRatchet {
	return C.daveSessionGetKeyRatchet(s.ptr, &char(user_id.str))
}

pub fn (mut s Session) process_commit(commit []u8) ! {
	res := C.daveSessionProcessCommit(s.ptr, &u8(commit.data), uint(commit.len))
	if isnil(res) {
		return error('dave: failed to process MLS commit')
	}
	C.daveCommitResultDestroy(res)
}

pub fn (mut s Session) set_external_sender(external_sender []u8) {
	C.daveSessionSetExternalSender(s.ptr, &u8(external_sender.data), uint(external_sender.len))
}

fn (s &Session) recognized_user_ptrs() []&char {
	mut ptrs := []&char{cap: s.recognized_users.len}
	for uid in s.recognized_users {
		ptrs << &char(uid.str)
	}
	return ptrs
}

pub fn (mut s Session) process_proposals(proposals []u8) []u8 {
	mut out_ptr := &u8(unsafe { nil })
	mut out_len := usize(0)
	C.daveSessionProcessProposals(s.ptr, &u8(proposals.data), usize(proposals.len), &out_ptr, &out_len)
	if isnil(out_ptr) || out_len == 0 {
		return []u8{}
	}
	defer {
		C.daveFree(out_ptr)
	}
	mut out := []u8{len: int(out_len)}
	unsafe {
		vmemcpy(out.data, out_ptr, int(out_len))
	}
	return out
}

pub fn (mut s Session) process_welcome(welcome []u8) ! {
	res := C.daveSessionProcessWelcome(s.ptr, &u8(welcome.data), usize(welcome.len))
	if isnil(res) {
		return error('dave: failed to process MLS welcome')
	}
	C.daveWelcomeResultDestroy(res)
}

pub fn (mut s Session) destroy() {
	if !isnil(s.ptr) {
		C.daveSessionDestroy(s.ptr)
		s.ptr = unsafe { nil }
	}
}

pub struct Encryptor {
mut:
	ptr &C.DAVEEncryptor
}

pub fn new_encryptor() Encryptor {
	return Encryptor{
		ptr: C.daveEncryptorCreate()
	}
}

pub fn (mut e Encryptor) set_key_ratchet(ratchet &C.DAVEKeyRatchet) {
	// Encryptor takes ownership of the C.DAVEKeyRatchet pointer
	C.daveEncryptorSetKeyRatchet(e.ptr, ratchet)
}

pub fn (mut e Encryptor) assign_ssrc(ssrc u32, codec Codec) {
	C.daveEncryptorAssignSsrcToCodec(e.ptr, ssrc, codec)
}

// encrypt writes ciphertext into `dst` (must be >= max_ciphertext_size) and returns bytes written.
pub fn (mut e Encryptor) encrypt(media_type MediaType, ssrc u32, frame []u8, mut dst []u8) !int {
	mut written := uint(0)
	rc := C.daveEncryptorEncrypt(e.ptr, media_type, ssrc, frame.data, uint(frame.len),
		dst.data, uint(dst.len), &written)
	if rc != 0 {
		return error('dave: encrypt failed with code ${rc}')
	}
	return int(written)
}

pub fn (mut e Encryptor) destroy() {
	if !isnil(e.ptr) {
		C.daveEncryptorDestroy(e.ptr)
		e.ptr = unsafe { nil }
	}
}

pub struct Decryptor {
mut:
	ptr &C.DAVEDecryptor
}

pub fn new_decryptor() Decryptor {
	return Decryptor{
		ptr: C.daveDecryptorCreate()
	}
}

pub fn (mut d Decryptor) transition_to_key_ratchet(ratchet &C.DAVEKeyRatchet) {
	C.daveDecryptorTransitionToKeyRatchet(d.ptr, ratchet)
}

pub fn (mut d Decryptor) decrypt(media_type MediaType, encrypted []u8, mut dst []u8) !int {
	mut written := uint(0)
	res := C.daveDecryptorDecrypt(d.ptr, media_type, encrypted.data, uint(encrypted.len),
		dst.data, uint(dst.len), &written)
	if res != .success {
		return error('dave: decrypt failed (${res})')
	}
	return int(written)
}

pub fn (mut d Decryptor) destroy() {
	if !isnil(d.ptr) {
		C.daveDecryptorDestroy(d.ptr)
		d.ptr = unsafe { nil }
	}
}
