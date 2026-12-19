module vi

import mv_i18n

fn get_event_player_translation() (string, mv_i18n.TranslationData) {
	return 'event.player', {
		// INFO: Playing event!
		'track_title':          'Bắt đầu chơi'
		'track_icon':           'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'author_title':         '`✒️` | Tác giả:'
		'request_title':        '`👤` | Người yêu cầu:'
		'volume_title':         '`🔊` | Âm lượng:'
		'queue_title':          '`💾` | Tổng số bài hát:'
		'duration_title':       '`🕒` | Thời lượng bài hát:'
		'total_duration_title': '`🕰️` | Tổng thời lượng danh sách phát:'
		'download_title':       '`⬇️` | Tải xuống:'
		// INFO: Same voice!
		'join_voice':           '`⚠️` | Bạn hiện đang không ở cùng kênh đàm thoại với tôi!'
		// INFO: QueueEnd event!
		'queue_end_desc':       '`🔚` | Bài hấ đã **kết thúc**!'
		// INFO: Song error!
		'error_desc':           '`⚠️` | Bài hát này đang bị lỗi. Tiến hành bỏ qua **bài hát** này!'
		// INFO: Auto function!
		'player_end':           '`🛑` | Bot đã rời <#{0}> bởi vì không còn ai ở kênh này!'
		'leave_pause':          '`⏸️` | Nhạc đã bị dừng lại bởi vì tôi đã bị bỏ lại 1 mình!'
		'leave_resume':         '`▶️` | Nhạc đã khởi động lại do có ai đó vào!'
	}
}
