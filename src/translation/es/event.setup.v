module es

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Setup handler!
		'setup_queuemsg':         '¡Únete a un canal de voz y reproduce canciones usando el nombre o la URL aquí!'
		'setup_playembed_author': 'No hay ninguna canción reproduciéndose actualmente.'
		// INFO: Update handler!
		'setup_author':           'Reproduciendo'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           'Volumen • {0}% | Duración total • {1}'
		'setup_content':          '**__Cola:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    '¡Únete a un canal de voz y reproduce canciones usando el nombre o la URL aquí!'
		// INFO: Status command!
		'status_create':          '**`📊` | Canal de Estado creado!**'
		'status_delete':          '**`📊` | Canal de Estado Eliminado!**'
		'status_enable':          '`⚠️` | ¡El Canal de Estado ya existe!'
		'status_null':            '`⚠️` | ¡Canal de estado no encontrado!'
		// INFO: Play!
		'play_track':             '`💾` | Cola **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | Cola **{0}** `{1}` • (**{2} Canciones**) • {3}'
		'play_result':            '`💾` | Cola **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | ¡Por favor proporcione un nombre de canción o URL válido!'
		'play_match':             '`⚠️` | ¡Canción no encontrada!'
		'play_emoji':             '`⚠️` | ¡No puedes reproducir canciones usando emoji!'
	}
}
