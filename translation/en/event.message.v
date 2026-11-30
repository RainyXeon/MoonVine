module en

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** is an advanced music bot with rich features!'
		'intro2':   '・Powered by **RainyXeon**'
		'intro3':   '・Partnered with **1sT - Services**'
		'prefix':   '・**Bot Prefix:** {0}'
		'ver':      '・**Bot Version:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**To get started:** {0}'
		'help2':    '・**To get more info:** {0}'
		'wel':      '👋 Welcome to {0}'
		'codename': '・**Codename:** `{0}`'
	}
}
