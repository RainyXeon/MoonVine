module es

import mv_i18n

fn get_error_translation() (string, mv_i18n.TranslationData) {
	return 'error', {
		// INFO: Invalid Number
		'number_invalid':        '`⚠️` | ¡Por favor, introduzca un número válido!'
		// INFO: Execute when invalid
		'no_node':               '`⚠️` | No se encontró ningún servidor Lavalink. ¡Por favor, inténtalo de nuevo después de **5 minutos**!'
		// INFO: No song is currently playing!
		'no_player':             '`⚠️` | ¡No hay canción en reproducción actualmente!'
		// INFO: Need to join voice & same voice to use command!
		'no_in_voice':           '`⚠️` | ¡No estás en un canal de voz!'
		'no_same_voice':         '`⚠️` | ¡No estás en el mismo canal de voz que yo!'
		// INFO: No permission!
		'no_perms':              '`⚠️` | ¡No tengo permiso **{0}** para ejecutar este comando!'
		'no_perms_channel':      '`⚠️` | ¡No tengo permiso **{0}** en <#{1}> para ejecutar este comando!'
		// INFO: Getting error!
		'unexpected_error':      '`⚠️` | Algo salió mal. ¡Inténtalo de nuevo!'
		// INFO: Client owner!
		'owner_only':            '`⚠️` | ¡No eres mi **Propietario**!'
		// INFO: No premium Event!
		'no_premium_author':     'Premium'
		'no_premium_desc':       '`⚠️` | ¡No eres un usuario Premium!'
		'no_guild_premium_desc': '`⚠️` | ¡No estás en un servidor premium!'
		// INFO: Rate limit!
		'ratelimit':             '`⚠️` | ¡Estás realizando acciones demasiado rápido! ¡Por favor, espera **{0} segundos**!'
		// INFO: Missing args
		'arg_error':             '`⚠️` | Argumento no válido. Por favor usa {0}'
		// INFO: Top.gg error
		'topgg_error_author':    '❌ | Error en Top.gg'
		'topgg_error_desc':      'Se ha producido una excepción al comprobar su voto en top.gg, esto puede deberse a que Top.gg está caído. Por favor, inténtelo de nuevo después de 5-10 minutos.'
		'topgg_vote_author':     '❌ | Aún no has votado'
		'topgg_vote_desc':       'Para usar este comando, ¡tienes que votar este bot!'
		'topgg_vote_button':     '¡Clic aquí para votar!'
	}
}
