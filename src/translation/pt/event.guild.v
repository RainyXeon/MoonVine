module pt

import mv_i18n

fn get_event_guild_translation() (string, mv_i18n.TranslationData) {
	return 'event.guild', {
		'joined_title':         '📥 Entrou em um servidor!'
		'leave_title':          '📥 Saiu de um servidor!'
		'guild_name':           'Nome'
		'guild_id':             'ID'
		'guild_owner':          'Proprietário'
		'guild_member_count':   'Contagem de membros'
		'guild_creation_date':  'Data de criação'
		'current_server_count': 'Contagem atual de servidores'
		'join_dm_title':        'Obrigado por escolher {0} como seu bot de música principal!'
	}
}
