module ko

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** 은 다양한 기능을 갖춘 고급 음악 봇입니다!'
		'intro2':   '・Powered by **RainyXeon**'
		'intro3':   '・Partnered with **1sT - Services**'
		'prefix':   '・**봇 접두사:** {0}'
		'ver':      '・**현재 버전:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**봇을 사용하려면:** {0}'
		'help2':    '・**봇 정보를 보려면:** {0}'
		'wel':      '👋 환영합니다 {0}'
		'codename': '・**프로젝트 이름:** `{0}`'
	}
}
