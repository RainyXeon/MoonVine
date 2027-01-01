module utils

import time
import net.urllib
import strconv

pub const song_default_search_artist = 'yorushika'

pub fn set_timeout(callback fn (), delay time.Duration) {
	spawn run_timeout(callback, delay)
}

fn run_timeout(callback fn (), delay time.Duration) {
	time.sleep(delay)
	callback()
}

pub fn is_double(s string) bool {
	if _ := strconv.atof64(s) {
		return true
	}
	return false
}

pub fn is_snowflake(id string) bool {
	if id.len < 17 || id.len > 20 {
		return false
	}
	for ch in id {
		if !ch.is_digit() {
			return false
		}
	}
	if _ := strconv.parse_uint(id, 10, 64) {
		return true
	}
	return false
}

pub fn snowflake_timestamp_ms(id string) i64 {
	return i64((id.u64() >> 22) + 1420070400000)
}

pub fn is_load_track_identifier(input string) bool {
	if input.starts_with('http://') || input.starts_with('https://') {
		return false
	}

	prefix, raw_query := input.split_once(':') or { return false }

	return prefix.len > 0 && !prefix.contains(' ') && raw_query.trim_space().len > 0
}

pub fn is_valid_url(input string) bool {
	u := urllib.parse(input) or { return false }
	return u.scheme != '' && u.host != ''
}

pub fn linkable_title(enable bool, title string, url string) string {
	return if enable { '[${title}](${url})' } else { title }
}

fn is_custom_emote_at(str string, start int) bool {
	mut i := start
	if i + 5 >= str.len || str[i] != `<` {
		return false
	}
	i++

	if str[i] == `a` {
		i++
	}
	if i >= str.len || str[i] != `:` {
		return false
	}
	i++

	name_start := i
	for i < str.len && (str[i].is_alnum() || str[i] == `_`) {
		i++
	}
	if i - name_start < 2 || i >= str.len || str[i] != `:` {
		return false
	}
	i++

	id_start := i
	for i < str.len && str[i].is_digit() {
		i++
	}
	id_len := i - id_start
	if id_len < 17 || id_len > 20 {
		return false
	}

	// Must close with '>'
	return i < str.len && str[i] == `>`
}

pub fn has_emotes(str string) bool {
	for i := 0; i < str.len; i++ {
		if str[i] == `<` && is_custom_emote_at(str, i) {
			return true
		}
	}

	for r in str.runes() {
		if (r >= 0x1F300 && r <= 0x1FAFF)
			|| (r >= 0x2600 && r <= 0x27BF)
			|| (r >= 0x1F1E6 && r <= 0x1F1FF) {
			return true
		}
	}

	return false
}
