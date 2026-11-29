module discord

import os
import encoding.base64
import json2
import net.http

pub type ImageData = string

pub enum ImageFormat {
	png
	jpeg
	gif
}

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

@[params]
pub struct AvatarOptions {
pub:
	size    int = 128 // Valid Discord sizes: 16, 32, 64, 128, 256, 512, 1024, 2048, 4096
	format  string // "webp", "png", "jpg", "jpeg", or "gif"
	dynamic bool = true
}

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
