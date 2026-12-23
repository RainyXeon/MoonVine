module translation

import libs.i18n

// INFO: importing languages
import src.translation.en
import src.translation.es
import src.translation.hi
import src.translation.ko
import src.translation.pt
import src.translation.ru
import src.translation.th
import src.translation.vi

pub fn get_translation() i18n.TranslationLanguage {
	mut data_map := i18n.TranslationLanguage{}
	add_translation(mut data_map, en.get_translation())
	add_translation(mut data_map, es.get_translation())
	add_translation(mut data_map, hi.get_translation())
	add_translation(mut data_map, ko.get_translation())
	add_translation(mut data_map, pt.get_translation())
	add_translation(mut data_map, ru.get_translation())
	add_translation(mut data_map, th.get_translation())
	add_translation(mut data_map, vi.get_translation())
	return data_map
}

fn add_translation(mut data_map i18n.TranslationLanguage, translation_lang string, translation_category i18n.TranslationCategory) {
	data_map[translation_lang] = translation_category
}
