module ru

import mv_i18n

fn get_event_message_translation() (string, mv_i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** - продвинутый музыкальный бот с богатыми возможностями!'
		'intro2':   '・Создано **DeepLunaria**'
		'prefix':   '・**Префикс бота:** {0}'
		'ver':      '・**Версия:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**Для начала:** {0}'
		'help2':    '・**Чтобы получить больше информации:** {0}'
		'wel':      '👋 Добро пожаловать в {0}'
		'codename': '・**Кодовое имя:** `{0}`'
	}
}
