module i18n

import i18n.context
import i18n.translation

pub struct Localization {
	data             context.TranslationLanguage
	default_language string
}

pub fn new_localization(default_language ?string) Localization {
	return Localization{
		data:             translation.get_translation()
		default_language: default_language or { 'en' }
	}
}

pub fn (this &Localization) get(lang string, category string, key string, args ...string) string {
	raw := this.data[lang][category][key] or {
		this.data[this.default_language][category][key] or { return key }
	}

	if args.len == 0 {
		return raw
	}

	mut replacements := []string{cap: args.len * 2}
	for i, arg in args {
		replacements << '{${i}}'
		replacements << arg
	}

	return raw.replace_each(replacements)
}
