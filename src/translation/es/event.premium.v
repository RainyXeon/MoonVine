module es

import mv_i18n

fn get_event_premium_translation() (string, mv_i18n.TranslationData) {
	return 'event.premium', {
		'display_name': 'Nombre para mostrar'
		'username':     'Nombre de usuario'
		'createdAt':    'Creado el'
		'redeemedAt':   'Canjeado en'
		'expiresAt':    'Caduca en'
		'plan':         'Plan'
		'title':        '💫 ¡Nuevo usuario se ha registrado exitosamente como premium!'
		'guild_title':  '💫 ¡Nuevo servidor se ha registrado exitosamente como premium!'
	}
}
