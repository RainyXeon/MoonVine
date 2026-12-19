module pt

import mv_i18n

fn get_event_premium_translation() (string, mv_i18n.TranslationData) {
	return 'event.premium', {
		'display_name': 'Nome de Exibição'
		'username':     'Nome de Usuário'
		'createdAt':    'Criado em'
		'redeemedAt':   'Resgatado em'
		'expiresAt':    'Expira em'
		'plan':         'Plano'
		'title':        '💫 Novo usuário acabou de se registrar com sucesso como premium!'
		'guild_title':  '💫 Novo servidor acabou de se registrar com sucesso como premium!'
	}
}
