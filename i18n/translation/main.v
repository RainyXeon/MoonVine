module translation

import i18n.context

// INFO: importing languages
import i18n.translation.en

pub fn get_translation() context.TranslationLanguage {
	mut data_map := context.TranslationLanguage{}
	add_translation(mut data_map, en.get_translation())
	return data_map
}

fn add_translation(mut data_map context.TranslationLanguage, translation_lang string, translation_category context.TranslationCategory) {
	data_map[translation_lang] = translation_category
}
