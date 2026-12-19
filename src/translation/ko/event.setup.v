module ko

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Setup handler!
		'setup_queuemsg':         '음성 채널에 참여하여 노래 이름 또는 URL로 노래를 대기열에 추가하세요!'
		'setup_playembed_author': '현재 재생 중인 노래가 없어요!'
		// INFO: Update handler!
		'setup_author':           '현재 재생 중...'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           '볼륨 • {0}% | 총 재생 시간 • {1}'
		'setup_content':          '**__대기열에 추가된 항목:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    '음성 채널에 참여하여 노래 이름 또는 URL로 노래를 대기열에 추가하세요!'
		// INFO: Status command!
		'status_create':          '**`📊` | Status 채널이 성공적으로 생성되었습니다.**'
		'status_delete':          '**`📊` | Status 채널이 성공적으로 제거되었습니다.**'
		'status_enable':          '`⚠️` | Status 채널이 이미 존재해요!'
		'status_null':            '`⚠️` | Status 채널을 찾을수 없어요!'
		// INFO: Play!
		'play_track':             '`💾` | 대기열에 추가되었어요! **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | 대기열에 추가되었어요! **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':            '`💾` | 대기열에 추가되었어요! **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | 알맞은 노래 이름 또는 URL을 입력해 주세요!'
		'play_match':             '`⚠️` | 노래를 찾을 수 없어요!'
		'play_emoji':             '`⚠️` | 이모지를 사용해서 노래를 재생할 수 없어요!'
	}
}
