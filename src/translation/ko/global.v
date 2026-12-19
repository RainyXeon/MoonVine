module ko

import mv_i18n

fn get_global_translation() (string, mv_i18n.TranslationData) {
	return 'global', {
		// INFO: Mode
		'enable':  '활성화'
		'disable': '비활성화'
	}
}
