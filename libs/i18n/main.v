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
mut:
	entries          []LocaleEntry
	mask             u64
	locales          []string
	default_language string
}

@[inline]
fn own_or_literal(s string) string {
	return if s.is_lit == 1 { s } else { s.clone() }
}

// new_localization builds a flat open-addressed lookup table and pre-parses
// placeholder templates once at startup while preserving the public API.
pub fn new_localization(default_language ?string, data TranslationLanguage) Localization {
	mut total_keys := 0
	mut locales := []string{cap: data.len}
	for lang, categories in data {
		locales << own_or_literal(lang)
		for _, keys in categories {
			total_keys += keys.len
		}
	}

	mut cap := 16
	target := total_keys * 2 + 1
	for cap < target {
		cap <<= 1
	}
	mask := u64(cap - 1)

	mut entries := []LocaleEntry{len: cap}
	for lang, categories in data {
		for category, keys in categories {
			for key, raw in keys {
				h := hash_triple(lang, category, key)
				parts, has_placeholders := parse_template(raw)
				mut idx := int(h & mask)
				for entries[idx].hash != 0 {
					if entries[idx].hash == h && entries[idx].lang == lang
						&& entries[idx].category == category && entries[idx].key == key {
						unsafe { free_locale_entry(mut entries[idx]) }
						break
					}
					idx = int((u64(idx) + 1) & mask)
				}
				entries[idx] = LocaleEntry{
					hash:             h
					lang:             own_or_literal(lang)
					category:         own_or_literal(category)
					key:              own_or_literal(key)
					raw:              own_or_literal(raw)
					parts:            parts
					has_placeholders: has_placeholders
				}
			}
		}
	}

	default_lang := default_language or { 'en' }
	return Localization{
		entries:          entries
		mask:             mask
		locales:          locales
		default_language: own_or_literal(default_lang)
	}
}

@[unsafe]
fn free_locale_entry(mut entry LocaleEntry) {
	unsafe {
		entry.lang.free()
		entry.category.free()
		entry.key.free()
		entry.raw.free()
		for mut part in entry.parts {
			part.text.free()
		}
		(&array(&entry.parts)).free()
	}
}

// free releases all lookup entries, parsed template parts, and locale tables.
@[unsafe]
pub fn (mut l Localization) free() {
	unsafe {
		for mut entry in l.entries {
			if entry.hash == 0 {
				continue
			}
			free_locale_entry(mut entry)
		}
		(&array(&l.entries)).free()
		l.locales.free()
		l.default_language.free()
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

// get_owned behaves like `get` but always returns a caller-owned string safe to `.free()`.
pub fn (this &Localization) get_owned(lang string, category string, key string, args ...string) string {
	slot := this.find_slot(lang, category, key) or { return key.clone() }
	entry := &this.entries[slot]
	if args.len == 0 || !entry.has_placeholders {
		return entry.raw.clone()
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
	mut res := []string{cap: this.locales.len}
	for locale in this.locales {
		res << own_or_literal(locale)
	}
	return res
}

@[inline]
fn (this &Localization) find_slot(lang string, category string, key string) ?int {
	if slot := this.probe_slot(lang, category, key) {
		return slot
	}
	if lang != this.default_language {
		return this.probe_slot(this.default_language, category, key)
	}
	return none
}

fn (this &Localization) probe_slot(lang string, category string, key string) ?int {
	if this.entries.len == 0 {
		return none
	}
	h := hash_triple(lang, category, key)
	mut idx := int(h & this.mask)
	for {
		entry := &this.entries[idx]
		if entry.hash == 0 {
			return none
		}
		if entry.hash == h && entry.lang == lang && entry.category == category && entry.key == key {
			return idx
		}
		idx = int((u64(idx) + 1) & this.mask)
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
	res := sb.str()
	unsafe { sb.free() }
	return res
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
