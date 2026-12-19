module vi

import mv_i18n

fn get_command_music_translation() (string, mv_i18n.TranslationData) {
	return 'command.music', {
		// INFO: Autoplay command!
		'autoplay_on':          '`✅` | Tính năng tự động phát hiện đã được **Bật**!'
		'autoplay_off':         '`❌` | Tính năng tự động phát hiện đã được **Đã tắt**!'
		// INFO: ClearQueue command!
		'clearqueue_msg':       '`🗑️` | Hàng đợi đã được **Xóa**!'
		// INFO: Forward command!
		'forward_msg':          '`⏩` | Đã chuyển tiếp tới `{0}`'
		'forward_beyond':       '`⚠️` | Bài hát sắp kết thúc. Bạn không thể Chuyển tiếp vượt quá nó!'
		// INFO: Join command!
		'join_msg':             '`🔊` | Đã tham gia {0}'
		'join_voice':           '`⚠️` | Bạn cần ở trong kênh thoại để sử dụng lệnh này!'
		'join_already':         '`⚠️` | Tôi đã ở {0}'
		// INFO: Stop command!
		'stop_msg':             '`⏹️` | Đã dừng **Người chơi**!'
		// INFO: Loop command!
		'loop_current':         '`🔁` | Vòng lặp hiện tại **Bài hát**!'
		'loop_all':             '`🔁` | Đang lặp **Hàng đợi**!'
		'unloop_all':           '`❌` | Bây giờ là vòng lặp **Đã tắt**!'
		'loop_invalid':         '`⚠️` | Chế độ vòng lặp không hợp lệ. Vui lòng sử dụng {0}!'
		'loop_already':         '`⚠️` | Chế độ vòng lặp đã có **{0}**!'
		// INFO: Lyrics command!
		'lyrics_title':         '📜 {0}'
		'lyrics_notfound':      '`⚠️` | Lời bài hát không được tìm thấy!'
		'lyrics_toolong':       '`⚠️` | Lời bài hát quá dài để hiển thị!'
		// INFO: Nowplaying command!
		'np_icon':              'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'np_title':             'Đang phát'
		'np_current_duration':  '`⏰` | Thời lượng hiện tại: `[{0} / {1}]`'
		// INFO: Pause command!
		'pause_msg':            '`⏸️` | Đã tạm dừng **Người chơi**!'
		// INFO: Play command!
		'play_track':           '`💾` | Đã thêm vào danh sách phát **{0}** `{1}` • {2}'
		'play_playlist':        '`💾` | Đã thêm vào danh sách phát **{0}** `{1}` • (**{2} Bài hát**) • {3}'
		'play_result':          '`💾` | Đã thêm vào danh sách phát **{0}** `{1}` • {2}'
		'play_arg':             '`⚠️` | Vui lòng cung cấp tên bài hát hoặc URL hợp lệ!'
		'play_match':           '`⚠️` | Bài hát không được tìm thấy!'
		'play_emoji':           '`⚠️` | Bạn không thể phát các bài hát bằng biểu tượng cảm xúc!'
		// INFO: File command!
		'file_notfound':        '`⚠️` | Vui lòng cung cấp một tệp hợp lệ!'
		'play_invalid_file':    '`⚠️` | Loại tệp không hợp lệ. Vui lòng sử dụng **mp3** hoặc **ogg**!'
		'play_warning_file':    '`⚠️` | Tôi không thể phát hiện loại Tệp. Vui lòng sử dụng **mp3** hoặc **ogg**!'
		// INFO: Previous command!
		'previous_msg':         '`⏮️` | Bỏ qua tới phần trước **Bài hát**!'
		'previous_notfound':    '`⚠️` | Không tìm thấy bài hát trước đó!'
		// INFO: Queue command!
		'queue_author':         '💾 {0}'
		'queue_description':    '`📀` | Đang phát:\n**{0}** `[{1}]` • {2}\n\n`💤` | Phần còn lại của hàng đợi:**{3}**'
		'queue_footer':         'Trang • {0}/{1} | Bài hát • {2} | Tổng thời lượng • {3}'
		'queue_notnumber':      '`⚠️` | Vui lòng cung cấp số trang hợp lệ!'
		'queue_page_notfound':  '`⚠️` | Chỉ có **{0} trang**!'
		// INFO: Replay command!
		'replay_msg':           '`🔄` | Đã phát lại **Bài hát**!'
		// INFO: Resume command!
		'resume_msg':           '`▶️` | Đã tiếp tục **Người chơi**!'
		// INFO: Rewind command!
		'rewind_msg':           '`⏪` | Đã tua lại về `{0}`'
		'rewind_beyond':        '`⚠️` | Bài hát vừa mới bắt đầu. Bạn không thể Tua lại ngoài nó!'
		// INFO: RemoveTrack command!
		'removetrack_desc':     '`🗑️` | Đã xóa **{0}** `{1}` • {2}'
		'removetrack_already':  '`⚠️` | Tôi không thể xóa bài hát đang phát!'
		'removetrack_notfound': '`⚠️` | Bài hát không được tìm thấy!'
		// INFO: Seek command!
		'seek_msg':             '`➿` | Đã tìm kiếm tới `{0}`'
		'seek_beyond':          '`⚠️` | Bạn không thể Tìm kiếm vượt quá thời lượng bài hát!'
		'seek_invalid':         '`⚠️` | Thời lượng tìm kiếm không hợp lệ. Vui lòng sử dụng dấu thời gian hợp lệ. Ví dụ: **1:30**!'
		// INFO: Shuffle command!
		'shuffle_msg':          '🔀 Đã xáo trộn hàng đợi'
		// INFO: Skip command!
		'skip_msg':             '`⏭️` | Đã bỏ qua **Bài hát**!'
		'skip_notfound':        '`⚠️` | Không tìm thấy bài hát nào để Bỏ qua!'
		// INFO: Volume command!
		'volume_msg':           '`🔊` | Âm lượng đã được đặt thành **{0}%**'
		'volume_invalid':       '`⚠️` | Khối lượng không hợp lệ. Vui lòng sử dụng số từ **1** đến **100**!'
		// INFO: Insert command!
		'insert_desc':          '`➕` | Đã chèn nhạc **{0}** `{1}` • {2}'
		'insert_already':       '`⚠️` | Tôi không thể chèn vào bài hát đang phát!'
		'insert_notfound':      '`⚠️` | Bài hát không được tìm thấy!'
	}
}
