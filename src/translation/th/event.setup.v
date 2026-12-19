module th

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Setup handler!
		'setup_queuemsg':         'เข้าห้องเสียงและเริ่มเล่นเพลงผ่านการส่งลิ้งค์เพลงหรือพิมพ์ชื่อเพลงได้เลย!'
		'setup_playembed_author': 'ตอนนี้ยังไม่มีเพลงไหนให้เล่นอยู่'
		// INFO: Update handler!
		'setup_author':           'กำลังเล่นเพลง'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]`'
		'setup_footer':           'ระดับเสียง • {0}% | ความยาวทั้งหมด • {1}'
		'setup_content':          '**__คิวเพลง:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    'เข้าห้องเสียงและเริ่มเล่นเพลงผ่านการส่งลิ้งค์เพลงหรือพิมพ์ชื่อเพลงได้เลย!'
		// INFO: Status command!
		'status_create':          '**`📊` | สร้างห้องสั่งเพลงแล้ว!**'
		'status_delete':          '**`📊` | ลบห้องสั่งเพลงแล้ว!**'
		'status_enable':          '`⚠️` | มีห้องสั่งเพลงอยู่แล้วน้าา!'
		'status_null':            '`⚠️` | ไม่พบห้องสั่งเพลงนะ?!'
		// INFO: Play!
		'play_track':             '`💾` | คิวเพลง **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | คืวเพลง **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':            '`💾` | คิวเพลง **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | ได้โปรดระบุชื่อเพลงหรือลิ้งค์เพลงที่ถูกต้อง!'
		'play_match':             '`⚠️` | ค้นหาเพลงไม่เจอ!'
		'play_emoji':             '`⚠️` | ท่านจะค้นหาเพลงด้วยอิโมจิไม่ได้!'
	}
}
