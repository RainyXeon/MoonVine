module th

import mv_i18n

fn get_event_premium_translation() (string, mv_i18n.TranslationData) {
	return 'event.premium', {
		'display_name': 'ชื่อ'
		'username':     'ชื่อผู้ใช้'
		'createdAt':    'สร้างวันที่'
		'redeemedAt':   'ถูกใช้งานวันที่'
		'expiresAt':    'หมดอายุวันที่'
		'plan':         'แผน'
		'title':        '💫 ลงทะเบียนสมาชิกพรีเมี่ยมคนใหม่สำเร็จแล้ว!!'
		'guild_title':  '💫 ลงทะเบียนพรีเมี่ยมสำหรับเซิร์ฟเวอร์สำเร็จแล้ว!!'
	}
}
