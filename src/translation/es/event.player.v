module es

import mv_i18n

fn get_event_player_translation() (string, mv_i18n.TranslationData) {
	return 'event.player', {
		// INFO: Playing event!
		'track_title':          'Empezar a Reproducir'
		'track_icon':           'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'author_title':         '`✒️` | Autor:'
		'request_title':        '`👤` | Solicitante:'
		'volume_title':         '`🔊` | Volumen:'
		'queue_title':          '`💾` | Longitud de cola:'
		'duration_title':       '`🕒` | Duración de la canción:'
		'total_duration_title': '`🕰️` | Duración de cola:'
		'download_title':       '`⬇️` | Descargar:'
		// INFO: Same voice!
		'join_voice':           '`⚠️` | ¡No estás en el mismo canal de voz que yo!'
		// INFO: QueueEnd event!
		'queue_end_desc':       '`🔚` | ¡La canción a **Terminado**!'
		// INFO: Song error!
		'error_desc':           '`⚠️` | La canción tiene un error. ¡Omitida la **Canción**!'
		// INFO: Auto function!
		'player_end':           '`🛑` | ¡He salido de <#{0}> porque no hay nadie en el canal de voz!'
		'leave_pause':          '`⏸️` | ¡La canción ha sido pausada porque me dejaron solo!'
		'leave_resume':         '`▶️` | ¡La canción ha sido reanudada porque alguien se ha unido!'
	}
}
