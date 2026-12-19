module th

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: Create command!
		'create_created':                               '`💿` | สร้างเพลย์ลิสต์ **{0}** • `{1}`'
		'create_toolong':                               '`⚠️` | ชื่อของเพลย์ลิสต์ยาวเกิน **16 ตัวอักษรไม่ได้**!'
		'des_toolong':                                  '`⚠️` | คำอธิบายของเพลย์ลิสต์ของท่านจะเกิน **1000 ตัวอักษรไม่ได้**!'
		'create_limit_playlist':                        '`⚠️` | คุณสร้างเพลย์ลิสต์ไม่เกิน **{0} เพลย์ลิสต์**!'
		// INFO: Add command!
		'add_track':                                    '`🔍` | ค้นหาเพลง **{0}** `{1}` • {2}'
		'add_playlist':                                 '`🔍` | ค้นหาเพลง **{0}** `{1}` • (**{2} Songs**) • {3}'
		'add_search':                                   '`🔍` | ค้นหาเพลง **{0}** `{1}` • {2}'
		'add_added':                                    '`➕` | เพิ่มเพลง **{0} เพลง** เข้าเพลย์ลิสต์ `{1}`'
		'add_match':                                    '`⚠️` | ได้โปรดระบุชื่อเพลงหรือลิ้งค์เพลงที่ถูกต้อง!'
		'add_owner':                                    '`⚠️` | ท่านไม่ใช่ **เจ้าของเพลย์ลิสต์อันนี้**!'
		'add_limit_track':                              '`⚠️` | คุณเพิ่มเพลงใส่เพลย์ลิสต์ได้ไม่เกิน **{0} เพลง**!'
		// INFO: Delete command!
		'delete_confirm':                               '`❓` | ท่านต้องการลบเพลย์ลิสต์ `{0} จริงหรอ?`'
		'delete_deleted':                               '`❌` | ลบเพลย์ลิสต์ `{0}`'
		'delete_notfound':                              '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'delete_no':                                    '`⚠️` | ยกเลิก **การลบเพลย์ลิสต์แล้ว**!'
		'delete_owner':                                 '`⚠️` | ท่านไม่ใช่ **เจ้าของเพลย์ลิสต์อันนี้**!'
		// INFO: Detail command!
		'detail_private':                               '`🔒` | เพลย์ลิสต์นี้เป็น **ส่วนตัวอยู่**!'
		'detail_embed_title':                           '{0}'
		'detail_embed_footer':                          'หน้าที่ • {0}/{1} | เพลง • {2} | ความยาวทั้งหมด • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • ช่อง: **{3}**'
		'detail_notfound':                              '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'detail_notnumber':                             '`⚠️` | หน้าต้องเป็นตัวเลขเท่านั้น!'
		'detail_page_notfound':                         '`⚠️` | มีเพียง **{0} หน้าเท่านั้น ที่ใช้ได้**!'
		// INFO: Import command!
		'import_private':                               '`🔒` | เพลย์ลิสต์นี้เป็น **ส่วนตัวอยู่**'
		'import_imported':                              '`💿` | เพิ่มเพลย์ลิสต์ **{0}** • `[{1}]` • (**{2} เพลง**) • {3}'
		'import_voice':                                 '`⚠️` | ท่านต้องเข้าช่องเสียงเท่านั้น ถึงจะใช้คำสั่งนี้ได้!'
		'import_empty':                                 '`⚠️` | เพลย์ลิสต์อันนี้ **ไม่มีเพลงอะไรเลย**!'
		// INFO: All command!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'หน้าที่ • {0}/{1} | เพลย์ลิสต์ • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} เพลง**) • สร้างเมื่อ: `[{3} ago]`'
		'view_notnumber':                               '`⚠️` | หน้าต้องเป็นตัวเลขเท่านั้น!'
		'view_page_notfound':                           '`⚠️` | มีเพียง **{0} หน้าเท่านั้น ที่ใช้ได้**!'
		// INFO: Remove command!
		'remove_removed':                               '`➖` | ลบเพลง **ตำแหน่งที่ {0}** ในเพลย์ลิสต์ `{1}`'
		'remove_notfound':                              '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'remove_song_notfound':                         '`⚠️` | หาเพลงบ่เจอ!'
		'remove_owner':                                 '`⚠️` | ท่านไม่ใช่ **เจ้าของเพลย์ลิสต์อันนี้**!'
		// INFO: SaveQueue command!
		'savequeue_saved':                              '`✅` | บันทึก **{0} เพลง** ลงในเพลย์ลิสต์ `{1}`'
		'savequeue_notfound':                           '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'savequeue_owner':                              '`⚠️` | ท่านไม่ใช่ **เจ้าของเพลย์ลิสต์อันนี้**!'
		'savequeue_no_new_saved':                       '`⚠️` | มีเพลงนี้อยู่ในเพลย์ลิสต์ `{0}`'
		'savequeue_no_tracks':                          '`⚠️` | ไม่มีเพลงที่กำลังเล่นอยู่!'
		// INFO: Info Command!
		'info_id':                                      '`🆔` | ไอดี:'
		'info_total':                                   '`🎵` | เพลงทั้งหมด:'
		'info_created':                                 '`📅` | สร้างเมื่อ:'
		'info_private':                                 '`👀` | การเปิดให้มองเห็นเป็น:'
		'info_owner':                                   '`👑` | เจ้าของเพลย์ลิสต์:'
		'info_des':                                     '`💬` | คำอธิบาย:'
		'no_des':                                       'ไม่มีคำอธิบายที่เจ้าของเพลย์ลิสต์แจ้งไว้!'
		'public':                                       'สาธารณะ'
		'private':                                      'ส่วนตัว'
		'invalid':                                      '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		// INFO: Editor command!
		'edit_playlist_id_label':                       'กรอก **ไอดีเพลย์ลิสต์อันใหม่ของคุณ**! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     'กรอก **ชื่อเพลย์ลิสต์ใหม่ของคุณ**!'
		'edit_playlist_des_label':                      'กรอก **คำอธิบายเพลย์ลิสต์ใหม่ของคุณ**!'
		'edit_playlist_private_label':                  'กรอกว่า **จะให้เพลย์ลิสต์ใหม่เปิดการมองเห็นเป็น**! `[public/private]`'
		'edit_success':                                 '`✅` | ดำเนินการแก้ไขเพลย์ลิสต์ `{0}`เสร็จสิ้น!'
		'edit_arg':                                     '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'edit_notfound':                                '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'edit_playlist_owner':                          '`⚠️` | ท่านไม่ใช่ **เจ้าของเพลย์ลิสต์อันนี้**!'
		'edit_invalid_id':                              '`⚠️` | กรุณากรอกไอดีเพลย์ลิสต์ที่ใช้ได้และไม่ซ้ำกับไอดพเพลย์ลิสต์อันอื่น!'
		'edit_invalid_mode':                            '`⚠️` | ตั้งค่าการเปิดการมองเห็นไม่ถูกต้อง กรุณาเลือก  **public** หรือ **private**!'
		// INFO: Editor interaction!
		'ineraction_edit_playlist_id_label':            'ไอดีเพลย์ลิสต์อันใหม่'
		'ineraction_edit_playlist_name_label':          'ชื่อเพลย์ลิสต์อันใหม่'
		'ineraction_edit_playlist_des_label':           'คำอธิบายเพลย์ลิสต์อันใหม่'
		'ineraction_edit_playlist_private_label':       'ปรับการเปิดการมองเห็นใหม่เป็น'
		'ineraction_edit_playlist_id_placeholder':      'กรอก **ไอดีเพลย์ลิสต์อันใหม่ของคุณ**! `[a-z, A-Z, 0-9]`'
		'ineraction_edit_playlist_name_placeholder':    'กรอก **ชื่อเพลย์ลิสต์ใหม่ของคุณ**!'
		'ineraction_edit_playlist_des_placeholder':     'กรอก **คำอธิบายเพลย์ลิสต์ใหม่ของคุณ**!'
		'ineraction_edit_playlist_private_placeholder': 'กรอกว่า **จะให้เพลย์ลิสต์ใหม่เปิดการมองเห็นเป็น**! `[public/private]]`'
		'ineraction_edit_success':                      '`✅` | ดำเนินการแก้ไขเพลย์ลิสต์ `{0}`เสร็จสิ้น!'
		'ineraction_edit_playlist_error':               '`⚠️` | เกิดข้อผิดพลาดบางอย่าง กรุณาลองใหม่อีกครั้ง!'
		'ineraction_edit_notfound':                     '`⚠️` | โปรดระบุไอดีเพลย์ลิสต์ให้ถูกต้อง!'
		'ineraction_edit_playlist_owner':               '`⚠️` | ท่านไม่ใช่ **เจ้าของเพลย์ลิสต์อันนี้**!'
		'ineraction_edit_invalid_id':                   '`⚠️` | กรุณากรอกไอดีเพลย์ลิสต์ที่ใช้ได้และไม่ซ้ำกับไอดพเพลย์ลิสต์อันอื่น!'
	}
}
