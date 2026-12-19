module hi

import mv_i18n

fn get_event_guild_translation() (string, mv_i18n.TranslationData) {
	return 'event.guild', {
		'joined_title':         '📥 Joined a guild!'
		'leave_title':          '📥 Left a guild!'
		'guild_name':           'Name'
		'guild_id':             'ID'
		'guild_owner':          'Owner'
		'guild_member_count':   'Member count'
		'guild_creation_date':  'Creation date'
		'current_server_count': 'Current server count'
		'join_dm_title':        'Thanks for choosing {0} as an primary music bot!'
	}
}
