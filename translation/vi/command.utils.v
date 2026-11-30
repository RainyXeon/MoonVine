module vi

import libs.i18n

fn get_command_utils_translation() (string, i18n.TranslationData) {
	return 'command.utils', {
		// INFO: Language command!
		'lang_set':         '`📙` | Ngôn ngữ đã được đổi thành **{0}**!'
		'lang_change':      '`📙` | Ngôn ngữ đã được đổi thành **{0}**!'
		'lang_perm':        '`⚠️` | Bạn ko có quyền để sử dụng lệnh này!'
		'provide_lang':     '`⚠️` | Ngôn ngữ mới ko hợp lệ. Vui lòng chỉ nhập\n`{0}`'
		// INFO: Shutdown command!
		'restart_msg':      '`🔌` | **Đang tắt nguồn bot**...'
		// INFO: Prefix command!
		'prefix_set':       '`㊙️` | Prefix đã được đặt thành **{0}**'
		'prefix_change':    '`㊙️` | Prefix đã được đặt thành **{0}**'
		'prefix_arg':       '`⚠️` | Vui lòng nhập 1 prefix mới hợp lệ!'
		'prefix_length':    '`⚠️` | Prefix không thể dài hơn **10 kí tự**!'
		// INFO: SongNoti command!
		'songnoti_set':     '`🔔` | Thông báo nhạc mới đã được đặt thành **{0}**!'
		'songnoti_already': '`⚠️` | Thông báo nhạc mới đã được đặt thành **{0}** trước đó!'
		// INFO: 24/7 command!
		'247_on':           '`✅` | Chế độ 24/7 đã được **bật**!'
		'247_off':          '`❌` | Chế độ 24/7 đã được **tắt**!'
		'247_already':      '`⚠️` | 24/7 đã ở chế độ **{0}** trước đó!'
		// INFO: Setup command!
		'setup_msg':        '**`⚙️` | Đã tạo thành công hệ thống yêu cầu nhạc** {0}\n```Lưu ý: Đừng xóa bát kì 1 tin nhắn nào trong kênh song-request để hệ thống này hoạt động!```'
		'setup_deleted':    '**`⚙️` | Đã xóa thành công hệ thống yêu cầu nhạc!**'
		'setup_topic':      '⏹ **Dừng**\n⏮️ **Trước đó**\n⏯ **Tạm dừng/Tiếp tục**\n⏭️ **Bỏ qua**\n🔁 **Lặp/Không lặp**'
		'setup_enable':     '`⚠️` | Hệ thống yêu cầu nhạc đã tồn tại!'
		'setup_null':       '`⚠️` | Không tìm thấy hệ thống yêu cầu nhạc!'
	}
}
