module vi

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** là một con bot nhạc nhiều tính năng và ổn định!'
		'intro2':   '・Phát triển bởi **RainyXeon**'
		'intro3':   '・Hợp tác với **1sT - Services**'
		'prefix':   '・**Prefix của bot:** {0}'
		'ver':      '・**Phiên bản:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**Để bắt đầu, hãy dùng lệnh:** {0}'
		'help2':    '・**Để Để biết thêm nhiều thông tin, hãy dùng lệnh:** {0}'
		'wel':      '👋 Chào mừng đến với {0}'
		'codename': '・**Mã sản phẩm:** `{0}`'
	}
}
