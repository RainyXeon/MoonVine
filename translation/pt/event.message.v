module pt

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Comando de Ajuda!
		'intro1':   '・**{0}** é um bot de música avançado com recursos ricos!'
		'intro2':   '・Desenvolvido por **RainyXeon**'
		'intro3':   '・Parceiro da **1sT - Services**'
		'prefix':   '・**Prefixo do Bot:** {0}'
		'ver':      '・**Versão do Bot:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**Para começar:** {0}'
		'help2':    '・**Para obter mais informações:** {0}'
		'wel':      '👋 Bem-vindo ao {0}'
		'codename': '・**Codinome:** `{0}`'
	}
}
