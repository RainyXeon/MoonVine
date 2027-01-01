module en

import libs.i18n

pub fn get_translation() (string, i18n.TranslationCategory) {
	mut data_map := i18n.TranslationCategory{}
	add_translation(mut data_map, get_common_translation())
	add_translation(mut data_map, get_filters_translation())
	add_translation(mut data_map, get_music_translation())
	add_translation(mut data_map, get_player_translation())
	add_translation(mut data_map, get_playlist_translation())
	add_translation(mut data_map, get_premium_translation())
	add_translation(mut data_map, get_setup_translation())
	add_translation(mut data_map, get_utilities_translation())
	return 'en', data_map
}

fn add_translation(mut data_map i18n.TranslationCategory, translation_category string, translation_data i18n.TranslationData) {
	data_map[translation_category] = translation_data
}
