module ru

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** - продвинутый музыкальный бот с богатыми возможностями!'
		'intro2':   '・Создано **RainyXeon**'
		'intro3':   '・Партнерство с **1sT - Услуги**'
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
