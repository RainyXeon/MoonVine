module vi

import mv_i18n

fn get_event_guild_translation() (string, mv_i18n.TranslationData) {
	return 'event.guild', {
		'joined_title':         '📥 Đã tham gia một server!'
		'leave_title':          '📥 Đã rời một server!'
		'guild_name':           'Tên server'
		'guild_id':             'ID'
		'guild_owner':          'Chủ sở hữu'
		'guild_member_count':   'Tổng số thành viên'
		'guild_creation_date':  'Ngày thành lập'
		'current_server_count': 'Tổng số server bot đã tham gia'
		'join_dm_title':        'Cảm ơn vì đã chọn {0} là bot nghe nhạc chính của server bạn!'
	}
}
