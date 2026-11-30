module es

import libs.i18n

fn get_global_translation() (string, i18n.TranslationData) {
	return 'global', {
		// INFO: Mode
		'enable':  'Habilitado'
		'disable': 'Deshabilitado'
	}
}
