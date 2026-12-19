module es

import mv_i18n

fn get_command_music_translation() (string, mv_i18n.TranslationData) {
	return 'command.music', {
		// INFO: Autoplay command!
		'autoplay_on':          '`✅` | ¡La reproducción automática ahora está **Habilitada**!'
		'autoplay_off':         '`❌` | ¡La reproducción automática ahora está **desactivada**!'
		'autoplay_already':     '`⚠️` | ¡Autoplay ya está **{0}**!'
		// INFO: ClearQueue command!
		'clearqueue_msg':       '`🗑️` | ¡La cola ha sido **borrada**!'
		// INFO: Forward command!
		'forward_msg':          '`⏭` | *Avanzar a:* `{0}`'
		'forward_beyond':       '`⚠️` | La canción está a punto de terminar. ¡No puedes avanzar más allá!'
		// INFO: Join command!
		'join_msg':             '`🔊` | Se unió a {0}'
		'join_voice':           '`⚠️` | ¡Necesitas estar en un canal de voz para usar este comando!'
		'join_already':         '`⚠️` | Ya estoy en {0}'
		// INFO: Stop command!
		'stop_msg':             '`⏹️` | ¡Detenido el **Jugador**!'
		// INFO: Loop command!
		'loop_current':         '`🔁` | ¡Bucle actual **Canción**!'
		'loop_all':             '`🔁` | ¡Bucle **Cola**!'
		'unloop_all':           '`❌` | ¡La reproducción automática ahora está **desactivada**!'
		'loop_invalid':         '`⚠️` | Modo bucle inválido. ¡Por favor usa {0}!'
		'loop_already':         '¡`⚠️` | ¡El modo bucle ya está **{0}**!'
		// INFO: Lyrics command!
		'lyrics_title':         '📜 {0}'
		'lyrics_notfound':      '`⚠️` | ¡Letras no encontradas!'
		'lyrics_toolong':       '`⚠️` | ¡Las letras son demasiado largas para ser mostradas!'
		// INFO: Nowplaying command!
		'np_icon':              'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'np_title':             'Reproduciendo ahora'
		'np_current_duration':  '`⏰` | Duración actual: `[{0} / {1}]`'
		// INFO: Pause command!
		'pause_msg':            '`⏸️` | ¡Pausado por **Jugador**!'
		// INFO: Play command!
		'play_track':           '`💾` | Cola **{0}** `{1}` • {2}'
		'play_playlist':        '`💾` | Cola **{0}** `{1}` • (**{2} Canciones**) • {3}'
		'play_result':          '`💾` | Cola **{0}** `{1}` • {2}'
		'play_arg':             '`⚠️` | ¡Por favor proporcione un nombre de canción o URL válido!'
		'play_match':           '`⚠️` | ¡Canción no encontrada!'
		'play_emoji':           '`⚠️` | ¡No puedes reproducir canciones usando emoji!'
		// INFO: File command!
		'file_notfound':        '`⚠️` | ¡Por favor proporcione un archivo válido!'
		'play_invalid_file':    '`⚠️` | Tipo de archivo inválido. ¡Por favor usa **mp3** o **ogg**!'
		'play_warning_file':    '`⚠️` | No pude detectar el tipo de archivo. ¡Por favor usa **mp3** o **ogg**!'
		// INFO: Previous command!
		'previous_msg':         '`⏮️` | ¡Saltó a la **Canción Anterior**!'
		'previous_notfound':    '`⚠️` | ¡No se encontró ninguna canción anterior!'
		// INFO: Queue command!
		'queue_author':         '💾 {0}'
		'queue_description':    '`📀` | Actualmente reproduciendo:\n**{0}** `[{1}]` • {2}\n\n`💤` | Resto de la Cola:**{3}**'
		'queue_footer':         'Página • {0}/{1} | Canción • {2} | Duración total • {3}'
		'queue_notnumber':      '`⚠️` | ¡Por favor proporcione un número de página válido!'
		'queue_page_notfound':  '`⚠️` | ¡Solo hay **{0} páginas**!'
		// INFO: Replay command!
		'replay_msg':           '`⏭️` | ¡Se saltó la **canción**!'
		// INFO: Resume command!
		'resume_msg':           '`▶️` | ¡Reanudó el **Jugador**!'
		// INFO: Rewind command!
		'rewind_msg':           '`⏮` | *Rebobinar a:* `{0}'
		'rewind_beyond':        '`⚠️` | Canción que acaba de comenzar. ¡No puedes rebobinar más allá!'
		// INFO: RemoveTrack command!
		'removetrack_desc':     '`🗑️` | Se eliminó **{0}** `{1}` • {2}'
		'removetrack_already':  '`⚠️` | ¡No puedo quitar una canción que ya está reproduciendo!'
		'removetrack_notfound': '`⚠️` | ¡Canción no encontrada!'
		// INFO: Seek command!
		'seek_msg':             '`➿` | Buscado en `{0}`'
		'seek_beyond':          '`⚠️` | ¡No puedes buscar más allá de la duración de la canción!'
		'seek_invalid':         '`⚠️` | Duración de búsqueda inválida. ¡Por favor usa una marca de tiempo válida, Ejemplo: **1:30**!'
		// INFO: Shuffle command!
		'shuffle_msg':          '🔀 Se ha mezclado la cola'
		// INFO: Skip command!
		'skip_msg':             '`⏭️` | ¡Se saltó la **canción**!'
		'skip_notfound':        '`⚠️` | ¡No se encontró ninguna canción para Saltar!'
		// INFO: Volume command!
		'volume_msg':           '`🔊` | El volumen se ha establecido en **{0}%**'
		'volume_invalid':       '`⚠️` | Volumen inválido. ¡Por favor usa un número entre **1** y **100**!'
	}
}
