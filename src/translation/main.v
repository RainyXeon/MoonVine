module translation

import mv_i18n

// INFO: importing languages
import translation.en
import translation.es
import translation.hi
import translation.ko
import translation.pt
import translation.ru
import translation.th
import translation.vi

pub fn get_translation() mv_i18n.TranslationLanguage {
	mut data_map := mv_i18n.TranslationLanguage{}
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

fn add_translation(mut data_map mv_i18n.TranslationLanguage, translation_lang string, translation_category mv_i18n.TranslationCategory) {
	data_map[translation_lang] = translation_category
}
