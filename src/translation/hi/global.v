module hi

import mv_i18n

fn get_global_translation() (string, mv_i18n.TranslationData) {
	return 'global', {
		// INFO: Mode
		'enable':  'सक्षम'
		'disable': 'अक्षम'
	}
}
