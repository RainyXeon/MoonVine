module es

import mv_i18n

fn get_event_guild_translation() (string, mv_i18n.TranslationData) {
	return 'event.guild', {
		'joined_title':         '📥 ¡Se unió a un servidor!'
		'leave_title':          '📥 ¡Dejó un servidor!'
		'guild_name':           'Nombre'
		'guild_id':             'ID'
		'guild_owner':          'Propietario/a'
		'guild_member_count':   'Contador de miembros'
		'guild_creation_date':  'Fecha de creación'
		'current_server_count': 'Número actual de servidores'
		'join_dm_title':        '¡Gracias por elegir {0} como un bot de música principal!'
	}
}
