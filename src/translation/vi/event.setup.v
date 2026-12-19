module vi

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Setup handler!
		'setup_queuemsg':         'Tham gia vào 1 kênh đàm thoại bất kì và nhập tên hoặc url bài hát vào đây!'
		'setup_playembed_author': 'Hiện đang không chơi nhạc nào!'
		// INFO: Update handler!
		'setup_author':           'Đang chơi'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           'Âm lượng • {0}% | Tổng thười lượng • {1}'
		'setup_content':          '**__Danh sách phát:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    'Tham gia vào 1 kênh đàm thoại bất kì và nhập tên hoặc url bài hát vào đây!'
		// INFO: Play!
		'play_track':             '`💾` | Đã thêm vào danh sách phát bài **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | Đã thêm vào danh sách phát bài **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':            '`💾` | Đã thêm vào danh sách phát bài **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | Vui lòng nhập 1 tên hoặc URL bài hát hợp lệ!'
		'play_match':             '`⚠️` | Không tìm thấy bài hát!'
		'play_emoji':             '`⚠️` | Bạn không thế chơi bài hát bằng emoji!'
	}
}
