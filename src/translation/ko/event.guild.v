module ko

import mv_i18n

fn get_event_guild_translation() (string, mv_i18n.TranslationData) {
	return 'event.guild', {
		'joined_title':         '📥 서버 참가 알림!'
		'leave_title':          '📥 서버 퇴장 알림!'
		'guild_name':           '서버 이름'
		'guild_id':             '서버 ID'
		'guild_owner':          '관리자'
		'guild_member_count':   '멤버 카운트'
		'guild_creation_date':  '서버 생성 날짜'
		'current_server_count': '서버 카운트'
		'join_dm_title':        '주 음악 봇으로 {0}을(를) 선택해 주셔서 감사합니다!'
	}
}
