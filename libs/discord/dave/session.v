module dave

// Session wraps a libdave MLS session and tracks recognized user IDs for the active group.
pub struct Session {
mut:
	ptr              &C.DAVESession
	recognized_users []string
}

// new_session allocates a new libdave MLS session handle.
pub fn new_session() !Session {
	ptr := C.daveSessionCreate(unsafe { nil }, unsafe { nil }, unsafe { nil }, unsafe { nil })
	if isnil(ptr) {
		return error('dave: failed to create MLS session')
	}
	return Session{
		ptr: ptr
	}
}

// init initializes the MLS session for version, channel_id, and self_user_id.
pub fn (mut s Session) init(version u16, channel_id u64, self_user_id string) {
	s.recognized_users = [self_user_id]
	C.daveSessionInit(s.ptr, version, channel_id, &char(self_user_id.str))
}

// add_recognized_user adds user_id to the session's recognized user list if not already present.
pub fn (mut s Session) add_recognized_user(user_id string) {
	if user_id != '' && user_id !in s.recognized_users {
		s.recognized_users << user_id
		C.daveSessionAddRecognizedUser(s.ptr, &char(user_id.str))
	}
}

// remove_recognized_user removes user_id from the session's recognized user list if present.
pub fn (mut s Session) remove_recognized_user(user_id string) {
	if user_id in s.recognized_users {
		s.recognized_users = s.recognized_users.filter(it != user_id)
		C.daveSessionRemoveRecognizedUser(s.ptr, &char(user_id.str))
	}
}

// get_marshalled_key_package returns the serialized MLS KeyPackage bytes for this session.
pub fn (s &Session) get_marshalled_key_package() []u8 {
	mut raw_ptr := &u8(unsafe { nil })
	mut len := uint(0)
	C.daveSessionGetMarshalledKeyPackage(s.ptr, &raw_ptr, &len)
	return copy_owned_bytes(raw_ptr, len)
}

// get_key_ratchet returns the libdave key ratchet pointer for user_id.
pub fn (s &Session) get_key_ratchet(user_id string) &C.DAVEKeyRatchet {
	return C.daveSessionGetKeyRatchet(s.ptr, &char(user_id.str))
}

// process_commit applies an incoming MLS commit payload to the session.
pub fn (mut s Session) process_commit(commit []u8) ! {
	res := C.daveSessionProcessCommit(s.ptr, &u8(commit.data), uint(commit.len))
	if isnil(res) {
		return error('dave: failed to process MLS commit')
	}
	C.daveCommitResultDestroy(res)
}

// set_external_sender installs the voice server's external sender credential on the session.
pub fn (mut s Session) set_external_sender(external_sender []u8) {
	C.daveSessionSetExternalSender(s.ptr, &u8(external_sender.data), uint(external_sender.len))
}

// process_proposals processes incoming MLS proposals and returns marshalled commit/welcome bytes, if any.
pub fn (mut s Session) process_proposals(proposals []u8) []u8 {
	mut out_ptr := &u8(unsafe { nil })
	mut out_len := uint(0)
	C.daveSessionProcessProposals(s.ptr, &u8(proposals.data), uint(proposals.len), &out_ptr, &out_len)
	return copy_owned_bytes(out_ptr, out_len)
}

// process_welcome joins an MLS group using an incoming welcome payload.
pub fn (mut s Session) process_welcome(welcome []u8) ! {
	res := C.daveSessionProcessWelcome(s.ptr, &u8(welcome.data), uint(welcome.len))
	if isnil(res) {
		return error('dave: failed to process MLS welcome')
	}
	C.daveWelcomeResultDestroy(res)
}

// destroy frees the underlying libdave session handle if it is still allocated.
pub fn (mut s Session) destroy() {
	if !isnil(s.ptr) {
		C.daveSessionDestroy(s.ptr)
		s.ptr = unsafe { nil }
	}
}
