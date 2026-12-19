module vi

import mv_i18n

fn get_event_premium_translation() (string, mv_i18n.TranslationData) {
	return 'event.premium', {
		'display_name': 'Tên hiển thị'
		'username':     'Tên người dùng'
		'createdAt':    'Tạo vào lúc'
		'redeemedAt':   'Đăng kí vào lúc'
		'expiresAt':    'Hết hạn lúc'
		'plan':         'Gói'
		'title':        '💫 Mội người dùng mới thành công đăng kí dịch vụ trả phí!'
		'guild_title':  '💫 Mội máy chủ mới thành công đăng kí dịch vụ trả phí!'
	}
}
