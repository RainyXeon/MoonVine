module voice

import crypto.aes
import libs.discord.dave
import net
import x.crypto.chacha20
import x.crypto.chacha20poly1305

const rtp_timestamp_step = u32(960)

// refresh_transport_cipher rebuilds the cached AES-GCM cipher when using aead_aes256_gcm_rtpsize.
pub fn (mut conn VoiceConnection) refresh_transport_cipher() {
	conn.gcm = none
	if conn.transport_mode == 'aead_aes256_gcm_rtpsize' && conn.secret_key.len == 32 {
		gcm := aes.new_aes_gcm(conn.secret_key) or {
			conn.log_at(.err, 'failed to initialize AES-GCM cipher: ${err}')
			return
		}
		conn.gcm = gcm
	}
}

// seal_transport_packet encrypts payload with the active AEAD transport mode and returns header || ciphertext || 4-byte nonce.
pub fn (mut conn VoiceConnection) seal_transport_packet(rtp_header []u8, payload []u8) ![]u8 {
	if conn.secret_key.len != 32 {
		return error('missing 32-byte transport secret_key (len=${conn.secret_key.len})')
	}

	conn.nonce_counter++
	n4 := conn.nonce_counter
	nonce4 := [u8(n4 >> 24), u8((n4 >> 16) & 0xff), u8((n4 >> 8) & 0xff), u8(n4 & 0xff)]

	mut sealed := []u8{}
	match conn.transport_mode {
		'aead_aes256_gcm_rtpsize' {
			mut nonce12 := []u8{len: aes.gcm_nonce_size, init: 0}
			for i in 0 .. 4 {
				nonce12[i] = nonce4[i]
			}
			if mut gcm := conn.gcm {
				sealed = gcm.encrypt(payload, nonce12, rtp_header)!
			} else {
				mut gcm := aes.new_aes_gcm(conn.secret_key)!
				conn.gcm = gcm
				sealed = gcm.encrypt(payload, nonce12, rtp_header)!
			}
		}
		'aead_xchacha20_poly1305_rtpsize' {
			mut nonce24 := []u8{len: chacha20poly1305.x_nonce_size, init: 0}
			for i in 0 .. 4 {
				nonce24[i] = nonce4[i]
			}
			sealed = chacha20poly1305.encrypt(payload, conn.secret_key, nonce24, rtp_header, chacha20.Options{})!
		}
		else {
			return error('unsupported transport mode: ${conn.transport_mode}')
		}
	}

	mut pkt := []u8{cap: rtp_header.len + sealed.len + nonce4.len}
	pkt << rtp_header
	pkt << sealed
	pkt << nonce4
	return pkt
}

// send_opus_frame packetizes, optionally DAVE-encrypts, seals, and writes a single Opus frame over UDP.
pub fn (mut conn VoiceConnection) send_opus_frame(opus_frame []u8) ! {
	if isnil(conn.udp) {
		return error('UDP socket is nil')
	}
	seq := conn.rtp_seq
	ts := conn.rtp_timestamp
	conn.rtp_seq++
	conn.rtp_timestamp += rtp_timestamp_step

	rtp_header := build_rtp_header(seq, ts, conn.ssrc)

	mut payload := opus_frame.clone()
	if conn.dave_version > 0 && conn.dave_ready {
		mut encrypted := []u8{len: opus_frame.len + 256}
		n := conn.encryptor.encrypt(dave.MediaType.audio, conn.ssrc, opus_frame, mut &encrypted) or {
			return error('DAVE encrypt failed: ${err}')
		}
		payload = encrypted[..n].clone()
	}

	pkt := conn.seal_transport_packet(rtp_header, payload)!
	conn.udp.write(pkt)!
}

fn build_ws_url(endpoint string) string {
	mut clean := endpoint.replace(':443', '').replace(':80', '')
	sep := if clean.contains('?') { '&' } else { '?' }
	return 'wss://${clean}${sep}v=8'
}

fn pick_mode(modes []string) string {
	for preferred in ['aead_xchacha20_poly1305_rtpsize', 'aead_aes256_gcm_rtpsize'] {
		if preferred in modes {
			return preferred
		}
	}
	return if modes.len > 0 { modes[0] } else { 'aead_xchacha20_poly1305_rtpsize' }
}

fn build_rtp_header(seq u16, ts u32, ssrc u32) []u8 {
	mut h := []u8{len: 12}
	h[0] = 0x80
	h[1] = 0x78
	h[2] = u8(seq >> 8)
	h[3] = u8(seq & 0xff)
	h[4] = u8(ts >> 24)
	h[5] = u8((ts >> 16) & 0xff)
	h[6] = u8((ts >> 8) & 0xff)
	h[7] = u8(ts & 0xff)
	h[8] = u8(ssrc >> 24)
	h[9] = u8((ssrc >> 16) & 0xff)
	h[10] = u8((ssrc >> 8) & 0xff)
	h[11] = u8(ssrc & 0xff)
	return h
}

fn discover_udp_endpoint(mut udp net.UdpConn, ssrc u32) !(string, u16) {
	mut req := []u8{len: 74, init: 0}
	req[1] = 0x01
	req[3] = 0x46
	req[4] = u8(ssrc >> 24)
	req[5] = u8(ssrc >> 16)
	req[6] = u8(ssrc >> 8)
	req[7] = u8(ssrc)

	udp.write(req)!

	mut resp := []u8{len: 74}
	n, _ := udp.read(mut resp)!
	if n < 74 {
		return error('short UDP discovery reply (${n} bytes)')
	}

	mut end := 8
	for end < 72 && resp[end] != 0 {
		end++
	}
	ip := resp[8..end].bytestr()
	port := (u16(resp[72]) << 8) | u16(resp[73])
	return ip, port
}
