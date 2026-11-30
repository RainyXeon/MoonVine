module i18n

import strings

struct TemplatePart {
	text      string
	arg_index int
}

struct LocaleEntry {
	hash             u64
	lang             string
	category         string
	key              string
	raw              string
	parts            []TemplatePart
	has_placeholders bool
}

pub struct Localization {
	entries          []LocaleEntry
	mask             usize
	locales          []string
	default_language string
}

// new_localization builds a flat open-addressed lookup table and pre-parses
// placeholder templates once at startup while preserving the public API.
pub fn new_localization(default_language ?string, data TranslationLanguage) Localization {
	mut total_keys := 0
	mut locales := []string{cap: data.len}
	for lang, categories in data {
		locales << lang
		for _, keys in categories {
			total_keys += keys.len
		}
	}

	mut cap := usize(16)
	target := usize(total_keys * 2 + 1)
	for cap < target {
		cap <<= 1
	}
	mask := cap - 1

	mut entries := []LocaleEntry{len: int(cap)}
	for lang, categories in data {
		for category, keys in categories {
			for key, raw in keys {
				h := hash_triple(lang, category, key)
				parts, has_placeholders := parse_template(raw)
				mut idx := usize(h) & mask
				for entries[idx].hash != 0 {
					if entries[idx].hash == h && entries[idx].lang == lang
						&& entries[idx].category == category && entries[idx].key == key {
						break
					}
					idx = (idx + 1) & mask
				}
				entries[idx] = LocaleEntry{
					hash:             h
					lang:             lang
					category:         category
					key:              key
					raw:              raw
					parts:            parts
					has_placeholders: has_placeholders
				}
			}
		}
	}

	return Localization{
		entries:          entries
		mask:             mask
		locales:          locales
		default_language: default_language or { 'en' }
	}
}

pub fn (this &Localization) get(lang string, category string, key string, args ...string) string {
	slot := this.find_slot(lang, category, key) or { return key }
	entry := &this.entries[slot]
	if args.len == 0 || !entry.has_placeholders {
		return entry.raw
	}
	return format_entry(entry, args)
}

@[inline]
pub fn (this &Localization) has_locale(lang string) bool {
	for locale in this.locales {
		if locale == lang {
			return true
		}
	}
	return false
}

@[inline]
pub fn (this &Localization) get_locales() []string {
	return this.locales.clone()
}

@[inline]
fn (this &Localization) find_slot(lang string, category string, key string) ?usize {
	if slot := this.probe_slot(lang, category, key) {
		return slot
	}
	if lang != this.default_language {
		return this.probe_slot(this.default_language, category, key)
	}
	return none
}

fn (this &Localization) probe_slot(lang string, category string, key string) ?usize {
	if this.entries.len == 0 {
		return none
	}
	h := hash_triple(lang, category, key)
	mut idx := usize(h) & this.mask
	for {
		entry := &this.entries[idx]
		if entry.hash == 0 {
			return none
		}
		if entry.hash == h && entry.lang == lang && entry.category == category && entry.key == key {
			return idx
		}
		idx = (idx + 1) & this.mask
	}
	return none
}

@[noinline]
fn format_entry(entry &LocaleEntry, args []string) string {
	mut extra := 0
	for arg in args {
		extra += arg.len
	}
	mut sb := strings.new_builder(entry.raw.len + extra)
	for part in entry.parts {
		if part.arg_index < 0 {
			sb.write_string(part.text)
		} else if part.arg_index < args.len {
			sb.write_string(args[part.arg_index])
		} else {
			sb.write_string(part.text)
		}
	}
	return sb.str()
}

@[inline]
fn hash_str(h_in u64, s string) u64 {
	mut h := h_in
	for i in 0 .. s.len {
		h ^= u64(s[i])
		h *= u64(1099511628211)
	}
	return h
}

@[inline]
fn hash_triple(lang string, category string, key string) u64 {
	mut h := hash_str(u64(14695981039346656037), lang)
	h ^= u64(0xff)
	h *= u64(1099511628211)
	h = hash_str(h, category)
	h ^= u64(0xff)
	h *= u64(1099511628211)
	h = hash_str(h, key)
	return if h == 0 { u64(1) } else { h }
}

fn parse_template(raw string) ([]TemplatePart, bool) {
	if !raw.contains('{') {
		return []TemplatePart{}, false
	}

	mut parts := []TemplatePart{}
	mut has_placeholders := false
	mut literal_start := 0
	mut i := 0
	for i < raw.len {
		if raw[i] == `{` {
			arg_idx, close_idx := parse_placeholder_token(raw, i)
			if arg_idx >= 0 {
				if i > literal_start {
					parts << TemplatePart{
						text:      raw[literal_start..i]
						arg_index: -1
					}
				}
				parts << TemplatePart{
					text:      raw[i..close_idx + 1]
					arg_index: arg_idx
				}
				has_placeholders = true
				literal_start = close_idx + 1
				i = literal_start
				continue
			}
		}
		i++
	}

	if !has_placeholders {
		return []TemplatePart{}, false
	}
	if literal_start < raw.len {
		parts << TemplatePart{
			text:      raw[literal_start..raw.len]
			arg_index: -1
		}
	}
	return parts, true
}

fn parse_placeholder_token(raw string, open_idx int) (int, int) {
	mut j := open_idx + 1
	if j >= raw.len {
		return -1, -1
	}
	first := raw[j]
	if first < `0` || first > `9` {
		return -1, -1
	}
	if first == `0` {
		if j + 1 < raw.len && raw[j + 1] == `}` {
			return 0, j + 1
		}
		return -1, -1
	}
	mut val := int(first - `0`)
	j++
	for j < raw.len {
		c := raw[j]
		if c == `}` {
			return val, j
		}
		if c < `0` || c > `9` {
			return -1, -1
		}
		val = val * 10 + int(c - `0`)
		j++
	}
	return -1, -1
}
