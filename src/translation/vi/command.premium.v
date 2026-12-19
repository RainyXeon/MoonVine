module vi

import mv_i18n

fn get_command_premium_translation() (string, mv_i18n.TranslationData) {
	return 'command.premium', {
		// INFO: Lệnh Tạo!
		'gen_author':               'Tạo Mã Premium'
		'gen_desc':                 '`🔑` | **Tạo mã thành công** `[{0}]`\n```\n{1}\n```\n`💰` | **Gói:** `{2}`\n`📅` | **Hết hạn vào ngày:** {3}'
		'gen_footer':               'Sử dụng • {0}redeem <code> để kích hoạt Premium'
		// INFO: Lệnh Hồ sơ!
		'profile_author':           'Hồ sơ Premium'
		'profile_error_desc':       '`⚠️` | **{0}** không phải là thành viên Premium!'
		'profile_desc':             '`👤` | **Người dùng:** `{0}`\n`💰` | **Gói:** `{1}`\n`📅` | **Hết hạn vào ngày:** {2}'
		// INFO: Lệnh Hồ sơ Guild!
		'guild_profile_author':     'Hồ sơ Guild Premium'
		'guild_profile_desc':       '`👤` | **Guild:** `{0}`\n`💰` | **Gói:** `{1}`\n`📅` | **Hết hạn vào ngày:** {2}'
		// INFO: Lệnh Redeem!
		'redeem_title':             'Kích hoạt Premium'
		'redeem_desc':              '`💰` | **Gói:** `{0}`\n`📅` | **Hết hạn vào ngày:** {1}'
		'redeem_already':           '`⚠️` | Bạn đã có tài khoản **Premium** rồi!'
		'redeem_invalid':           '`⚠️` | Mã không hợp lệ. Vui lòng thử lại hoặc sử dụng mã đúng!'
		'redeem_invalid_mode':      '`⚠️` | Chế độ kích hoạt Premium không hợp lệ! Vui lòng chỉ định là `guild` hoặc `user`!'
		'redeem_already_guild':     '`⚠️` | Guild đã có **Premium** rồi!'
		// INFO: Lệnh Xóa!
		'remove_desc':              '`✅` | Xóa Premium thành công cho {0}!'
		'remove_already':           '`⚠️` | {0} đã không có Premium!'
		'remove_no_params':         '`⚠️` | Vui lòng chỉ định **tên người dùng** hoặc **ID của người dùng** để xóa Premium!'
		'remove_404':               '`⚠️` | {0} không phải là **thành viên Premium**!'
		// INFO: Lệnh Xóa Guild!
		'guild_remove_desc':        '`✅` | Xóa Premium thành công cho Guild {0}!'
		'guild_remove_already':     '`⚠️` | Guild {0} đã không có Premium!'
		'guild_remove_no_params':   '`⚠️` | Vui lòng chỉ định **ID của Guild** để xóa Premium!'
		'guild_remove_404':         '`⚠️` | Guild {0} không phải là **Guild Premium**!'
		// INFO: Lệnh Danh sách Guild
		'guild_list_title':         '💫 Danh sách Guild có Premium!'
		'guild_list_notnumber':     '`⚠️` | Trang chỉ có thể là số!'
		'guild_list_page_notfound': '`⚠️` | Chỉ có **{0} trang** có sẵn!'
		// INFO: Lệnh Danh sách Người dùng
		'list_title':               '💫 Danh sách người dùng có Premium'
		'list_notnumber':           '`⚠️` | Trang chỉ có thể là số!'
		'list_page_notfound':       '`⚠️` | Chỉ có **{0} trang** có sẵn!'
	}
}
