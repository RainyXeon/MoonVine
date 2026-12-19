module pt

import mv_i18n

fn get_command_music_translation() (string, mv_i18n.TranslationData) {
	return 'command.music', {
		// INFO: Comando de Reprodução Automática!
		'autoplay_on':          '`✅` | A Reprodução Automática está agora **Ativada**!'
		'autoplay_off':         '`❌` | A Reprodução Automática está agora **Desativada**!'
		'autoplay_already':     '`⚠️` | A Reprodução Automática já está **{0}**!'
		// INFO: Comando de Limpar Fila!
		'clearqueue_msg':       '`🗑️` | A Fila foi **Limpada**!'
		// INFO: Comando de Avançar!
		'forward_msg':          '`⏩` | Avançado para `{0}`'
		'forward_beyond':       '`⚠️` | A música está prestes a terminar. Não é possível avançar além disso!'
		// INFO: Comando de Entrar!
		'join_msg':             '`🔊` | Entrei em {0}'
		'join_voice':           '`⚠️` | Você precisa estar em um canal de voz para usar este comando!'
		'join_already':         '`⚠️` | Já estou em {0}'
		// INFO: Comando de Parar!
		'stop_msg':             '`⏹️` | O **Player** foi Parado!'
		// INFO: Comando de Repetição!
		'loop_current':         '`🔁` | Repetindo a **Música Atual**!'
		'loop_all':             '`🔁` | Repetindo a **Fila**!'
		'unloop_all':           '`❌` | A Repetição está agora **Desativada**!'
		'loop_invalid':         '`⚠️` | Modo de Repetição inválido. Por favor, use {0}!'
		'loop_already':         '`⚠️` | O modo de Repetição já está **{0}**!'
		// INFO: Comando de Letras!
		'lyrics_title':         '📜 {0}'
		'lyrics_notfound':      '`⚠️` | Letras não encontradas!'
		'lyrics_toolong':       '`⚠️` | As letras são muito longas para serem exibidas!'
		// INFO: Comando de Tocando Agora!
		'np_icon':              'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'np_title':             'Tocando Agora'
		'np_current_duration':  '`⏰` | Duração Atual: `[{0} / {1}]`'
		// INFO: Comando de Pausa!
		'pause_msg':            '`⏸️` | O **Player** foi Pausado!'
		// INFO: Comando de Tocar!
		'play_track':           '`💾` | Adicionada **{0}** `{1}` • {2}'
		'play_playlist':        '`💾` | Adicionada **{0}** `{1}` • (**{2} Músicas**) • {3}'
		'play_result':          '`💾` | Adicionada **{0}** `{1}` • {2}'
		'play_arg':             '`⚠️` | Por favor, forneça um nome de música ou URL válido!'
		'play_match':           '`⚠️` | Música não encontrada!'
		'play_emoji':           '`⚠️` | Não é possível tocar músicas usando emoji!'
		// INFO: Comando de Arquivo!
		'file_notfound':        '`⚠️` | Por favor, forneça um Arquivo válido!'
		'play_invalid_file':    '`⚠️` | Tipo de Arquivo inválido. Por favor, use **mp3** ou **ogg**!'
		'play_warning_file':    '`⚠️` | Não consegui detectar o tipo de Arquivo. Por favor, use **mp3** ou **ogg**!'
		// INFO: Comando de Anterior!
		'previous_msg':         '`⏮️` | Pulado para a Música **Anterior**!'
		'previous_notfound':    '`⚠️` | Nenhuma música anterior foi encontrada!'
		// INFO: Comando de Fila!
		'queue_author':         '💾 {0}'
		'queue_description':    '`📀` | Tocando Atualmente:\n**{0}** `[{1}]` • {2}\n\n`💤` | Resto da Fila:**{3}**'
		'queue_footer':         'Página • {0}/{1} | Músicas • {2} | Duração Total • {3}'
		'queue_notnumber':      '`⚠️` | Por favor, forneça um número de página válido!'
		'queue_page_notfound':  '`⚠️` | Existem apenas **{0} Páginas**!'
		// INFO: Comando de Repetir Música!
		'replay_msg':           '`🔄` | A música foi Reproduzida novamente!'
		// INFO: Comando de Retomar!
		'resume_msg':           '`▶️` | O **Player** foi Retomado!'
		// INFO: Comando de Retroceder!
		'rewind_msg':           '`⏪` | Retrocedido para `{0}`'
		'rewind_beyond':        '`⚠️` | A música acabou de começar. Não é possível retroceder além disso!'
		// INFO: Comando de Remover Música!
		'removetrack_desc':     '`🗑️` | Removida **{0}** `{1}` • {2}'
		'removetrack_already':  '`⚠️` | Não posso remover uma música que já está tocando!'
		'removetrack_notfound': '`⚠️` | Música não encontrada!'
		// INFO: Comando de Procurar!
		'seek_msg':             '`➿` | Procurado para `{0}`'
		'seek_beyond':          '`⚠️` | Não é possível procurar além da duração da música!'
		'seek_invalid':         '`⚠️` | Duração de procura inválida. Por favor, use um timestamp válido. Exemplo: **1:30**!'
		// INFO: Comando de Embaralhar!
		'shuffle_msg':          '🔀 A Fila foi Embaralhada'
		// INFO: Comando de Pular!
		'skip_msg':             '`⏭️` | Música **Pulada**!'
		'skip_notfound':        '`⚠️` | Nenhuma música foi encontrada para pular!'
		// INFO: Comando de Volume!
		'volume_msg':           '`🔊` | O Volume foi definido para **{0}%**'
		'volume_invalid':       '`⚠️` | Volume inválido. Por favor, use um número entre **1** e **100**!'
		// INFO: Comando de Inserir Música!
		'insert_desc':          '`➕` | Inserida **{0}** `{1}` • {2}'
		'insert_already':       '`⚠️` | Não posso inserir uma música que já está tocando!'
		'insert_notfound':      '`⚠️` | Música não encontrada!'
	}
}
