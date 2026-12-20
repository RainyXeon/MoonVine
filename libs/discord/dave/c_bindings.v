module dave

#flag -I @DIR/c/include

// --- Linux (i386, amd64, arm64) ---
$if linux {
	$if i386 {
		#flag -L @DIR/c/lib/linux_x86
	} $else $if amd64 {
		#flag -L @DIR/c/lib/linux_x86_64
	} $else $if arm64 {
		#flag -L @DIR/c/lib/linux_arm64
	}
	#flag -ldave -lmlspp -lhpke -ltls_syntax -lbytes -lssl -lcrypto -lstdc++ -lpthread -ldl
}

// --- Windows (i386, amd64, arm64) ---
$if windows {
	$if i386 {
		#flag -L @DIR/c/lib/windows_x86
	} $else $if amd64 {
		#flag -L @DIR/c/lib/windows_x86_64
	} $else $if arm64 {
		#flag -L @DIR/c/lib/windows_arm64
	}
	#flag -static -ldave -lmlspp -lhpke -ltls_syntax -lbytes -lssl -lcrypto -lstdc++ -lpthread -lws2_32 -lcrypt32 -lbcrypt
}

#include "dave/dave.h"

// Opaque C handles
pub struct C.DAVESession {}

pub struct C.DAVEKeyRatchet {}

pub struct C.DAVEEncryptor {}

pub struct C.DAVEDecryptor {}

pub struct C.DAVECommitResult {}

pub struct C.DAVEWelcomeResult {}

// MediaType identifies the media stream kind and matches libdave's DAVEMediaType enum.
pub enum MediaType as u8 {
	audio = 0
	video = 1
}

// Codec identifies the media codec for SSRC assignment and matches libdave's DAVECodec enum.
pub enum Codec as u8 {
	unknown = 0
	opus    = 1
	vp8     = 2
	vp9     = 3
	h264    = 4
	h265    = 5
	av1     = 6
}

// DecryptorResultCode represents the outcome of a libdave decryption call.
pub enum DecryptorResultCode as u8 {
	success             = 0
	decryption_failure  = 1
	missing_key_ratchet = 2
	invalid_nonce       = 3
	missing_cryptor     = 4
}

// LoggingSeverity classifies log messages emitted by libdave's log sink callback.
pub enum LoggingSeverity as i32 {
	verbose = 0
	info    = 1
	warning = 2
	error   = 3
	none    = 4
}

// DAVEMLSFailureCallback receives MLS failure notifications from libdave.
pub type DAVEMLSFailureCallback = fn (source &char, reason &char, user_data voidptr)

// DAVEEncryptorProtocolVersionChangedCallback is invoked when the encryptor protocol version changes.
pub type DAVEEncryptorProtocolVersionChangedCallback = fn (user_data voidptr)

// DAVEDecryptorTransitionCallback is invoked when the decryptor completes a key ratchet transition.
pub type DAVEDecryptorTransitionCallback = fn (user_data voidptr)

// DAVELogSinkCallback receives log events emitted by libdave.
pub type DAVELogSinkCallback = fn (severity LoggingSeverity, file &char, line i32, message &char)

// --- Logs ---
fn C.daveSetLogSinkCallback(callback DAVELogSinkCallback)

// --- Session Management ---
fn C.daveMaxSupportedProtocolVersion() u16
fn C.daveSessionCreate(context voidptr, auth_session_id &char, callback DAVEMLSFailureCallback, user_data voidptr) &C.DAVESession
fn C.daveSessionDestroy(session &C.DAVESession)
fn C.daveSessionInit(session &C.DAVESession, version u16, group_id u64, self_user_id &char)
fn C.daveSessionReset(session &C.DAVESession)
fn C.daveSessionSetProtocolVersion(session &C.DAVESession, version u16)
fn C.daveSessionGetProtocolVersion(session &C.DAVESession) u16
fn C.daveSessionGetLastEpochAuthenticator(session &C.DAVESession, authenticator &&u8, length &uint)
fn C.daveSessionSetExternalSender(session &C.DAVESession, external_sender &u8, length uint)
fn C.daveSessionProcessProposals(
	session &C.DAVESession,
	proposals &u8,
	proposals_length uint,
	out_commit_welcome &&u8,
	out_commit_welcome_length &uint
)

fn C.daveSessionProcessWelcome(
	session &C.DAVESession,
	welcome &u8,
	welcome_length uint
) &C.DAVEWelcomeResult
fn C.daveSessionProcessCommit(session &C.DAVESession, commit &u8, length uint) &C.DAVECommitResult
fn C.daveSessionGetMarshalledKeyPackage(session &C.DAVESession, key_package &&u8, length &uint)
fn C.daveSessionGetKeyRatchet(session &C.DAVESession, user_id &char) &C.DAVEKeyRatchet
fn C.daveSessionGetPairwiseFingerprint(session &C.DAVESession, version u16, user_id &char, callback fn (fingerprint &u8, length uint, user_data voidptr), user_data voidptr)
fn C.daveSessionAddRecognizedUser(session &C.DAVESession, user_id &char)
fn C.daveSessionRemoveRecognizedUser(session &C.DAVESession, user_id &char)

// --- Commit / Welcome Result Helpers ---
fn C.daveCommitResultIsFailed(result &C.DAVECommitResult) bool
fn C.daveCommitResultIsIgnored(result &C.DAVECommitResult) bool
fn C.daveCommitResultGetRosterMemberIds(result &C.DAVECommitResult, roster_ids &&u64, roster_ids_length &uint)
fn C.daveCommitResultGetRosterMemberSignature(result &C.DAVECommitResult, roster_id u64, signature &&u8, length &uint)
fn C.daveCommitResultDestroy(result &C.DAVECommitResult)
fn C.daveWelcomeResultGetRosterMemberIds(result &C.DAVEWelcomeResult, roster_ids &&u64, roster_ids_length &uint)
fn C.daveWelcomeResultDestroy(result &C.DAVEWelcomeResult)

// --- Key Ratchet ---
fn C.daveKeyRatchetDestroy(key_ratchet &C.DAVEKeyRatchet)

// --- Encryptor ---
fn C.daveEncryptorCreate() &C.DAVEEncryptor
fn C.daveEncryptorDestroy(encryptor &C.DAVEEncryptor)
fn C.daveEncryptorSetKeyRatchet(encryptor &C.DAVEEncryptor, key_ratchet &C.DAVEKeyRatchet)
fn C.daveEncryptorSetPassthroughMode(encryptor &C.DAVEEncryptor, passthrough_mode bool)
fn C.daveEncryptorHasKeyRatchet(encryptor &C.DAVEEncryptor) bool
fn C.daveEncryptorIsPassthroughMode(encryptor &C.DAVEEncryptor) bool
fn C.daveEncryptorAssignSsrcToCodec(encryptor &C.DAVEEncryptor, ssrc u32, codec Codec)
fn C.daveEncryptorGetProtocolVersion(encryptor &C.DAVEEncryptor) u16
fn C.daveEncryptorGetMaxCiphertextByteSize(encryptor &C.DAVEEncryptor, media_type MediaType, frame_size uint) uint
fn C.daveEncryptorEncrypt(encryptor &C.DAVEEncryptor, media_type MediaType, ssrc u32, frame &u8, frame_size uint, encrypted_frame &u8, encrypted_frame_capacity uint, bytes_written &uint) int
fn C.daveEncryptorSetProtocolVersionChangedCallback(encryptor &C.DAVEEncryptor, callback DAVEEncryptorProtocolVersionChangedCallback, user_data voidptr)
fn C.daveEncryptorReset(encryptor &C.DAVEEncryptor)

// --- Decryptor ---
fn C.daveDecryptorCreate() &C.DAVEDecryptor
fn C.daveDecryptorDestroy(decryptor &C.DAVEDecryptor)
fn C.daveDecryptorTransitionToKeyRatchet(decryptor &C.DAVEDecryptor, key_ratchet &C.DAVEKeyRatchet)
fn C.daveDecryptorTransitionToPassthroughMode(decryptor &C.DAVEDecryptor, passthrough_mode bool)
fn C.daveDecryptorDecrypt(decryptor &C.DAVEDecryptor, media_type MediaType, encrypted_frame &u8, encrypted_frame_size uint, frame &u8, frame_capacity uint, bytes_written &uint) DecryptorResultCode
fn C.daveDecryptorGetMaxPlaintextByteSize(decryptor &C.DAVEDecryptor, media_type MediaType, encrypted_frame_size uint) uint
fn C.daveDecryptorReset(decryptor &C.DAVEDecryptor)

// --- Memory Cleanup ---
fn C.daveFree(ptr voidptr)
