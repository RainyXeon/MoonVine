module es

import mv_i18n

fn get_event_message_translation() (string, mv_i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** es un bot avanzado de música con características completas.'
		'intro2':   '・Impulsado por **DeepLunaria**'
		'prefix':   '・**Prefijo del bot:** {0}'
		'ver':      '・**Versión del Bot:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**Para empezar:** {0}'
		'help2':    '・**Para obtener más información:** {0}'
		'wel':      '👋 Bienvenido a {0}'
		'codename': '・**Codename:** `{0}`'
	}
}
