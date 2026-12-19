module vi

import mv_i18n

fn get_global_translation() (string, mv_i18n.TranslationData) {
	return 'global', {
		// INFO: Mode
		'enable':  'Đã bật'
		'disable': 'Đã tắt'
	}
}
