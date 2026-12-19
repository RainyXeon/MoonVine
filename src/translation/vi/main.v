module vi

import mv_i18n

pub fn get_translation() (string, mv_i18n.TranslationCategory) {
	mut data_map := mv_i18n.TranslationCategory{}
	add_translation(mut data_map, get_button_music_translation())
	add_translation(mut data_map, get_command_filter_translation())
	add_translation(mut data_map, get_command_info_translation())
	add_translation(mut data_map, get_command_music_translation())
	add_translation(mut data_map, get_command_playlist_translation())
	add_translation(mut data_map, get_command_premium_translation())
	add_translation(mut data_map, get_command_utils_translation())
	add_translation(mut data_map, get_error_translation())
	add_translation(mut data_map, get_event_guild_translation())
	add_translation(mut data_map, get_event_message_translation())
	add_translation(mut data_map, get_event_player_translation())
	add_translation(mut data_map, get_event_premium_translation())
	add_translation(mut data_map, get_event_setup_translation())
	add_translation(mut data_map, get_global_translation())
	return 'vi', data_map
}

fn add_translation(mut data_map mv_i18n.TranslationCategory, translation_category string, translation_data mv_i18n.TranslationData) {
	data_map[translation_category] = translation_data
}
