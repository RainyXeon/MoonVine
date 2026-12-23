module core

import encoding.base64
import json2
import net.http
import net.urllib
import os
import time
import strings

// ImageData is a base64-encoded data URI accepted by Discord image fields.
pub type ImageData = string

// ImageFormat identifies the image encoding used when constructing ImageData from raw bytes.
pub enum ImageFormat {
	png
	jpeg
	gif
}

// from_file reads an image file from path and encodes it as a Discord data URI.
pub fn ImageData.from_file(path string) !ImageData {
	bytes := os.read_bytes(path)!
	ext := os.file_ext(path).to_lower()
	mime := match ext {
		'.png' { 'image/png' }
		'.jpg', '.jpeg' { 'image/jpeg' }
		'.gif' { 'image/gif' }
		else { return error('Unsupported image extension: ${ext}') }
	}
	encoded := base64.encode(bytes)
	return ImageData('data:${mime};base64,${encoded}')
}

// from_bytes encodes raw image bytes with the specified format into a Discord data URI.
pub fn ImageData.from_bytes(bytes []u8, format ImageFormat) ImageData {
	mime := match format {
		.png { 'image/png' }
		.jpeg { 'image/jpeg' }
		.gif { 'image/gif' }
	}
	encoded := base64.encode(bytes)
	return ImageData('data:${mime};base64,${encoded}')
}

// check_response turns Discord's HTTP error response into its structured API
// error before a caller attempts to decode the body as a success payload.
pub fn check_response(res http.Response) ! {
	if res.status_code >= 200 && res.status_code < 300 {
		return
	}
	if api_err := parse_discord_error(res.body) {
		return error(api_err.pretty())
	}
	return error('Discord HTTP Error [${res.status_code}]: ${res.body}')
}

// decode_response validates the HTTP status and decodes a JSON response.
pub fn decode_response[T](res http.Response) !T {
	check_response(res)!
	return json2.decode[T](res.body) or {
		return error('Failed to decode Discord response: ${err}')
	}
}

// decode_response_list validates and decodes a JSON array response.
pub fn decode_response_list[T](res http.Response) ![]T {
	check_response(res)!
	return json2.decode[[]T](res.body) or {
		return error('Failed to decode Discord response: ${err}')
	}
}

// AvatarOptions configures the generated URL format and size for display_avatar_url.
@[params]
pub struct AvatarOptions {
pub:
	size    int = 128 // Valid Discord sizes: 16, 32, 64, 128, 256, 512, 1024, 2048, 4096
	format  string // "webp", "png", "jpg", "jpeg", or "gif"
	dynamic bool = true
}

// display_avatar_url builds a Discord CDN URL for a user's avatar or default embed avatar.
pub fn display_avatar_url(user_id string, avatar_hash string, opts AvatarOptions) string {
	base_url := 'https://cdn.discordapp.com'

	if avatar_hash == '' {
		id_num := user_id.u64()
		default_index := (id_num >> 22) % 6
		return '${base_url}/embed/avatars/${default_index}.png'
	}

	mut ext := if opts.format != '' { opts.format } else { 'webp' }
	if opts.dynamic && avatar_hash.starts_with('a_') {
		ext = 'gif'
	}

	return '${base_url}/avatars/${user_id}/${avatar_hash}.${ext}?size=${opts.size}'
}

fn audit_reason_header(reason ?string) !http.Header {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	return header
}

fn build_query(pairs []string) string {
	return if pairs.len > 0 { '?${pairs.join('&')}' } else { '' }
}

pub fn set_timeout(callback fn (), delay time.Duration) &time.Timer {
	mut timer := time.new_timer(delay)
	spawn fn [mut timer, callback] () {
		if _ := <-timer.c {
			callback()
		}
	}()
	return timer
}
