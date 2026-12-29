module translation

import libs.i18n

// INFO: importing languages
import app.translation.en

pub fn get_translation() i18n.TranslationLanguage {
	mut data_map := i18n.TranslationLanguage{}
	add_translation(mut data_map, en.get_translation())
	return data_map
}

fn add_translation(mut data_map i18n.TranslationLanguage, translation_lang string, translation_category i18n.TranslationCategory) {
	data_map[translation_lang] = translation_category
}
