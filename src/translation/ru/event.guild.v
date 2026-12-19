module ru

import mv_i18n

fn get_event_guild_translation() (string, mv_i18n.TranslationData) {
	return 'event.guild', {
		'joined_title':         '📥 Вступил сервер!'
		'leave_title':          '📥 Покинул сервер!'
		'guild_name':           'Название'
		'guild_id':             'ID'
		'guild_owner':          'Владелец'
		'guild_member_count':   'Количество пользователей'
		'guild_creation_date':  'Дата создания'
		'current_server_count': 'Текущее количество серверов'
		'join_dm_title':        'Спасибо, что выбрали {0} в качестве основного музыкального бота!'
	}
}
