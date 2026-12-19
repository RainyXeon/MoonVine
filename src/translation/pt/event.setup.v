module pt

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Manipulador de Configuração!
		'setup_queuemsg':         'Junte-se a um canal de voz e reproduza músicas usando nome ou URL aqui!'
		'setup_playembed_author': 'Nenhuma música está sendo reproduzida no momento'
		// INFO: Manipulador de Atualização!
		'setup_author':           'Reproduzindo'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           'Volume • {0}% | Duração Total • {1}'
		'setup_content':          '**__Fila:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    'Junte-se a um canal de voz e reproduza músicas usando nome ou URL aqui!'
		// INFO: Comando de Status!
		'status_create':          '**`📊` | Canal de Status Criado!**'
		'status_delete':          '**`📊` | Canal de Status Excluído!**'
		'status_enable':          '`⚠️` | Canal de Status já existe!'
		'status_null':            '`⚠️` | Canal de Status não encontrado!'
		// INFO: Play!
		'play_track':             '`💾` | Adicionada na fila **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | Adicionada na fila **{0}** `{1}` • (**{2} Músicas**) • {3}'
		'play_result':            '`💾` | Adicionada na fila **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | Por favor, forneça um nome de música ou URL válidos!'
		'play_match':             '`⚠️` | Música não encontrada!'
		'play_emoji':             '`⚠️` | Você não pode reproduzir músicas usando emojis!'
	}
}
