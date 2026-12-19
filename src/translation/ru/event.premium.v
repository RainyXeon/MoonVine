module ru

import mv_i18n

fn get_event_premium_translation() (string, mv_i18n.TranslationData) {
	return 'event.premium', {
		'display_name': 'Отображаемое имя'
		'username':     'Ник'
		'createdAt':    'Создано в'
		'redeemedAt':   'Получено в'
		'expiresAt':    'Истекает через'
		'plan':         'План'
		'title':        '💫 Новый пользователь только что успешно получил премиум!'
		'guild_title':  '💫 Этот ДС сервер только что успешно зарегистрировала премиум!'
	}
}
