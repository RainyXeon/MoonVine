module vi

import mv_i18n

fn get_button_music_translation() (string, mv_i18n.TranslationData) {
	return 'button.music', {
		'queue_author':      '💾 {0}'
		'queue_description': '`📀` | Hiện đang chơi:\n**{0}** `[{1}]` • {2}\n\n`💤` | Hàng chờ:**{3}**'
		'queue_footer':      'Trang • {0}/{1} | Tổng số bài hát • {2} | Tổng thời lượng • {3}'
		// INFO: Pause
		'pause_msg':         '`⏸️` | Đã tạm dừng **bài hát**!'
		'resume_msg':        '`▶️` | Đã tiếp tục lại **bài hát**!'
		// INFO: Skip
		'skip_msg':          '`⏭️` | Đã bỏ qua **bài hát**!'
		'skip_notfound':     '`⚠️` | Không có bài hát để bỏ qua!'
		// INFO: Stop
		'stop_msg':          '`⏹️` | Đã dừng **bài hát**!'
		// INFO: Volume
		'volup_msg':         '`🔊` | Đã tăng âm lượng lên **{0}%**'
		'voldown_msg':       '`🔉` | Đã giảm âm lượng xuống **{0}%**'
		'volume_max':        '`⚠️` | Bot đã ở mức âm lượng cao nhất!'
		'volume_min':        '`⚠️` | Bot đã ở mức âm lượng thấp nhất!'
		// INFO: Clear
		'clear_msg':         '`🗑️` | Đã xóa toàn bộ **danh sách phát**!'
		// INFO: Loop
		'loop_current':      '`🔁` | Đã lặp lại **bài hát**!'
		'loop_all':          '`🔁` | Đã lặp lại **danh sách phát**!'
		'unloop_all':        '`❌` | Đã tắt chế độ **lặp lại**!'
		'loop_invalid':      '`⚠️` | Chế độ lặp lại không hợp lệ. Vui lòng chỉ nhập {0}!'
		'loop_already':      '`⚠️` | Chế độ lặp lại đã được chuyển thành **{0}** trước đó!'
		// INFO: Previous
		'previous_msg':      '`⏮️` | Đã quay trở lại bài hát trước đó!'
		'previous_notfound': '`⚠️` | Không tìm thấy bài hát trước đó!'
		// INFO: Shuffle
		'shuffle_msg':       '🔀 Đã xáo trộn danh sách phát'
		// INFO: Reset command!
		'reset_on':          '`❌` | Filter đã được **đặt lại**!'
		'reset_already':     '`⚠️` | Filter đã được **đặt lại** trước đó!'
		// INFO: All filter command!
		'filter_on':         '`✅` | Filter {0} đã được **bật**!'
		'filter_already':    '`⚠️` | Filter {0} đã ở được bật trước đó!'
	}
}
