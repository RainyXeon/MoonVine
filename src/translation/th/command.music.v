module th

import mv_i18n

fn get_command_music_translation() (string, mv_i18n.TranslationData) {
	return 'command.music', {
		// INFO: Autoplay command!
		'autoplay_on':          '`✅` | การเล่นอัตโนมัติได้ถูก **เปิดใช้งาน**!'
		'autoplay_off':         '`❌` | การเล่นอัตโนมัติได้ถูก **ปิดใช้งาน**!'
		'autoplay_already':     '`⚠️` | การเล่นอัตโนมัติได้ถูก **{0}** ไปแล้ว!'
		// INFO: ClearQueue command!
		'clearqueue_msg':       '`🗑️` | คิวเพลงทั้งหมดถูก **เคลียร์แล้ว**!'
		// INFO: Forward command!
		'forward_msg':          '`⏩` | ข้ามเวลาไปยัง `{0}`'
		'forward_beyond':       '`⚠️` | ช้าก่อน  ท่านไม่สามารถข้ามเกินระยะเวลาของเพลงได้!'
		// INFO: Join command!
		'join_msg':             '`🔊` | เข้าร่วมช่องเสียง {0}'
		'join_voice':           '`⚠️` | ท่านต้องเข้าช่องเสียงเท่านั้น ถึงจะใช้คำสั่งนี้ได้!'
		'join_already':         '`⚠️` | ผมอยู่ในช่องเสียง {0} นี้อยู่แล้ว'
		// INFO: Stop command!
		'stop_msg':             '`⏹️` | หยุด **การเล่นเพลงแล้ว**!'
		// INFO: Loop command!
		'loop_current':         '`🔁` | ลูปเพลง **ปัจจุบัน**!'
		'loop_all':             '`🔁` | ลูปเพลง **ทั้งคิวเพลง**!'
		'unloop_all':           '`❌` | ยกเลิก **การวนลูปทั้งหมดแล้ว**!'
		'loop_invalid':         '`⚠️` | วนลูปไม่ถูกนะ? ลองใช้โหมด {0} ดู!'
		'loop_already':         '`⚠️` | การวนลูปอยู่ในโหมด **{0}** อยู่แล้วนะ!'
		// INFO: Lyrics command!
		'lyrics_title':         '📜 {0}'
		'lyrics_notfound':      '`⚠️` | หาเนื้อเพลงไม่เจอ!'
		'lyrics_toolong':       '`⚠️` | เนื้อเพลงยาวเกินไปที่จะแสดงใน Discord ได้!'
		// INFO: Nowplaying command!
		'np_icon':              'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'np_title':             'กำลังเล่นเพลง'
		'np_current_duration':  '`⏰` | ระยะในปัจจุบันนี้: `[{0} / {1}]`'
		// INFO: Pause command!
		'pause_msg':            '`⏸️` | หยุด **การเล่นเพลงชั่วคราว**!'
		// INFO: Play command!
		'play_track':           '`💾` | คิวเพลง **{0}** `{1}` • {2}'
		'play_playlist':        '`💾` | คืวเพลง **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':          '`💾` | คิวเพลง **{0}** `{1}` • {2}'
		'play_arg':             '`⚠️` | ได้โปรดระบุชื่อเพลงหรือลิ้งค์เพลงที่ถูกต้อง!'
		'play_match':           '`⚠️` | ค้นหาเพลงไม่เจอ!'
		'play_emoji':           '`⚠️` | ท่านจะค้นหาเพลงด้วยอิโมจิไม่ได้!'
		// INFO: File command!
		'file_notfound':        '`⚠️` | กรุณาระบุประเภทไฟล์เสียงให้ถูกต้อง!'
		'play_invalid_file':    '`⚠️` | ไฟล์เสียงไม่ถูกต้อง ลองใช้ไฟล์ประเภท **mp3** หรือ **ogg** ดู!'
		'play_warning_file':    '`⚠️` | ตรวจไฟล์เสียงไม่ได้ ลองใช้ไฟล์ประเภท **mp3** หรือ **ogg** ดู!'
		// INFO: Previous command!
		'previous_msg':         '`⏮️` | ข้ามไป **เพลงก่อนหน้า**!'
		'previous_notfound':    '`⚠️` | ไม่มีเพลงก่อนหน้าให้ข้ามไป!'
		// INFO: Queue command!
		'queue_author':         '💾 {0}'
		'queue_description':    '`📀` | กำลังเล่นเพลง:\n**{0}** `[{1}]` • {2}\n\n`💤` | คืวที่เหลือ:**{3}**'
		'queue_footer':         'หน้าที่ • {0}/{1} | เพลง • {2} | ระยะเวลาทั้งหมด • {3}'
		'queue_notnumber':      '`⚠️` | หน้าต้องระบุแค่ตัวเลขเท่านั้น!'
		'queue_page_notfound':  '`⚠️` | มีเพียง **{0} หน้าเท่านั้นที่หาได้**!'
		// INFO: Replay command!
		'replay_msg':           '`🔄` | เล่นเพลง  **ซ้ำอีกรอบ**!'
		// INFO: Resume command!
		'resume_msg':           '`▶️` | เพลงถูก  **หยุดชั่วคราว**!'
		// INFO: Rewind command!
		'rewind_msg':           '`⏪` | ย้อนไปยัง `{0}`'
		'rewind_beyond':        '`⚠️` | ช้าก่อน! ท่านไม่สามารถย้อนเกินระยะของเพลงได้นะ!'
		// INFO: RemoveTrack command!
		'removetrack_desc':     '`🗑️` | ลบเพลง **{0}** `{1}` • {2}'
		'removetrack_already':  '`⚠️` | ไม่สามารถลบเพลงที่กำลังเล่นให้ท่านฟังอยู่ได้!'
		'removetrack_notfound': '`⚠️` | หาเพลงที่จะลบไม่เจอ!'
		// INFO: Seek command!
		'seek_msg':             '`➿` | ข้ามไปยัง `{0}`'
		'seek_beyond':          '`⚠️` | ท่านไม่สามารถข้าม/ย้อน เกินความยาวของเพลงได้!'
		'seek_invalid':         '`⚠️` | ข้าม/ย้อนเพลงไม่ได้! ลองใช้ตัวเลขให้ถูกต้อง อย่างเช่น: **1:30**!'
		// INFO: Shuffle command!
		'shuffle_msg':          '🔀 คิวเพลงได้ถูก **สุ่มเรียบร้อย**!'
		// INFO: Skip command!
		'skip_msg':             '`⏭️` | เพลงได้ถูก **ข้ามแล้ว**!'
		'skip_notfound':        '`⚠️` | ไม่มีเพลงให้ข้าม!'
		// INFO: Volume command!
		'volume_msg':           '`🔊` | ระดับเสียงถูกเปลี่ยนเป็น **{0}%**'
		'volume_invalid':       '`⚠️` | ท่านสามารถตั้งระดับเสียงได้แค่  **1** ถึง **100** เท่านั้น!'
		// INFO: RemoveTrack command!
		'insert_desc':          '`➕` | แทรกเพลง **{0}** `{1}` • {2}'
		'insert_already':       '`⚠️` | ผมไม่สามารถสอดเพลงแทรกเพลงเดิมที่กำลังเล่นอยู่ในขณะนี้ได้!'
		'insert_notfound':      '`⚠️` | หาเพลงที่จะแทรกไม่เจอ!'
	}
}
