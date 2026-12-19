module es

import mv_i18n

fn get_button_music_translation() (string, mv_i18n.TranslationData) {
	return 'button.music', {
		'queue_author':      '💾 {0}'
		'queue_description': '`📀` | Actualmente reproduciendo:\n**{0}** `[{1}]` • {2}\n\n`💤` | Resto de la fila:**{3}**'
		'queue_footer':      'Página • {0}/{1} | Canción • {2} | Duración total • {3}'
		// INFO: Pause
		'pause_msg':         '`⏸️` | ¡Pausó al **Jugador**!'
		'resume_msg':        '`▶️` | ¡Reanudó al **Jugador**!'
		// INFO: Skip
		'skip_msg':          '`⏭️` | ¡Se saltó la **canción**!'
		'skip_notfound':     '`⚠️` | ¡No se encontró ninguna canción para Saltar!'
		// INFO: Stop
		'stop_msg':          '`⏹️` | ¡Detenido el **Jugador**!'
		// INFO: Volume
		'volup_msg':         '`🔊` | Volúmen cambiado a **{0}%**'
		'voldown_msg':       '`🔉` | Volúmen cambiado a **{0}%**'
		'volume_invalid':    '`⚠️` | Volumen inválido. Por favor usa un número entre **1** y **100**!'
		'volume_max':        '`⚠️` | ¡El jugador ya está al volumen máximo!'
		'volume_min':        '`⚠️` | ¡El jugador ya tiene el volumen mínimo!'
		// INFO: Clear
		'clear_msg':         '`🗑️` | ¡La cola ha sido **limpiada**!'
		// INFO: Loop
		'loop_current':      '`🔁` | Bucle actual **Canción**!'
		'loop_all':          '`🔁` | Bucle **Cola**!'
		'unloop_all':        '`❌` | Bucle ahora está **Desactivado**!'
		'loop_invalid':      '`⚠️` | Modo bucle inválido. Por favor usa {0}!'
		'loop_already':      '`⚠️` | ¡El modo bucle ya es **{0}**!'
		// INFO: Previous
		'previous_msg':      '`⏮️` | ¡Saltó a la **Canción Anterior**!'
		'previous_notfound': '`⚠️` | ¡No se encontró ninguna canción anterior!'
		// INFO: Shuffle
		'shuffle_msg':       '🔀 Mezclada la Cola'
	}
}
