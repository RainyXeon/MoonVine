module pt

import mv_i18n

fn get_button_music_translation() (string, mv_i18n.TranslationData) {
	return 'button.music', {
		'queue_author':      '💾 {0}'
		'queue_description': '`📀` | Tocando Atualmente:\n**{0}** `[{1}]` • {2}\n\n`💤` | Restante da Fila:**{3}**'
		'queue_footer':      'Página • {0}/{1} | Músicas • {2} | Duração Total • {3}'
		// INFO: Pause
		'pause_msg':         '`⏸️` | **Player** Pausado!'
		'resume_msg':        '`▶️` | **Player** Retomado!'
		// INFO: Skip
		'skip_msg':          '`⏭️` | Música **Pulada**!'
		'skip_notfound':     '`⚠️` | Nenhuma música encontrada para pular!'
		// INFO: Stop
		'stop_msg':          '`⏹️` | **Player** Parado!'
		// INFO: Volume
		'volup_msg':         '`🔊` | Volume alterado para **{0}%**'
		'voldown_msg':       '`🔉` | Volume alterado para **{0}%**'
		'volume_invalid':    '`⚠️` | Volume inválido. Por favor, use um número entre **1** e **100**!'
		'volume_max':        '`⚠️` | O player já está no volume máximo!'
		'volume_min':        '`⚠️` | O player já está no volume mínimo!'
		// INFO: Clear
		'clear_msg':         '`🗑️` | A fila foi **Limpada**!'
		// INFO: Loop
		'loop_current':      '`🔁` | Repetindo a música **Atual**!'
		'loop_all':          '`🔁` | Repetindo a **Fila**!'
		'unloop_all':        '`❌` | Repetição **Desativada**!'
		'loop_invalid':      '`⚠️` | Modo de repetição inválido. Por favor, use {0}!'
		'loop_already':      '`⚠️` | O modo de repetição já está **{0}**!'
		// INFO: Previous
		'previous_msg':      '`⏮️` | Voltou para a música **Anterior**!'
		'previous_notfound': '`⚠️` | Nenhuma música anterior encontrada!'
		// INFO: Shuffle
		'shuffle_msg':       '🔀 Fila **Embaralhada**'
		// INFO: Todos os comandos de filtro!
		'filter_on':         '`✅` | Filtro {0} está agora **ativado**!'
		'filter_already':    '`⚠️` | O filtro {0} já está **ativado**!'
		// INFO: Comando de reset!
		'reset_on':          '`❌` | Filtro foi **Resetado**!'
		'reset_already':     '`⚠️` | O filtro já foi **Resetado**!'
	}
}
