module th

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** บอทคุณภาพดีเริ่ดพร้อมกับคำสั่งคุณภาพอีกมากมาย!'
		'intro2':   '・สนับสนุนโดย **RainyXeon**'
		'intro3':   '・พันธมิตรกับ **1sT - Services**'
		'prefix':   '・**Prefix ของบอทคือ:** {0}'
		'ver':      '・**ตอนนี้บอทเวอร์ชั่น:** `{0}`'
		'djs':      '・**Discord.js:** `{0}`'
		'lavalink': '・**Autofix:** `{0}`'
		'help1':    '・**เริ่มต้นการใช้งานโดย:** {0}'
		'help2':    '・**วิธีเอาข้อมูลเพิ่มเติมโดย:** {0}'
		'wel':      '👋 ยินดีต้อนรับสู่บอท {0}'
		'codename': '・**Codename:** `{0}`'
	}
}
