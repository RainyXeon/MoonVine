module en

import i18n.context

pub fn get_translation() (string, context.TranslationCategory) {
	mut data_map := context.TranslationCategory{}
	add_translation(mut data_map, get_command_info_translation())
	return 'en', data_map
}

fn add_translation(mut data_map context.TranslationCategory, translation_category string, translation_data context.TranslationData) {
	data_map[translation_category] = translation_data
}
