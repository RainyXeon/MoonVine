module i18n

pub struct Localization {
	data             TranslationLanguage
	default_language string
}

pub fn new_localization(default_language ?string, data TranslationLanguage) Localization {
	return Localization{
		data:             data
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

pub fn (this &Localization) has_locale(lang string) bool {
	return lang in this.data
}

pub fn (this &Localization) get_locales() []string {
	return this.data.keys()
}