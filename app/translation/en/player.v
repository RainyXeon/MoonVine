module en

import libs.i18n

fn get_player_translation() (string, i18n.TranslationData) {
	return 'player', {
		'track_title':          'Started Playing'
		'author_title':         '`✒️` | Author:'
		'request_title':        '`👤` | Requester:'
		'volume_title':         '`🔊` | Volume:'
		'queue_title':          '`💾` | Queue Length:'
		'duration_title':       '`🕒` | Song Duration:'
		'total_duration_title': '`🕰️` | Queue Duration:'
		'download_title':       '`⬇️` | Download:'
		'queue_end_desc':       '`🔚` | Song has been **Ended**!'
		'error_desc':           '`⚠️` | Song has error. Skipped the **Song**!'
		'player_end':           '`🛑` | I left <#{0}> because there is no one in the voice channel!'
		'leave_pause':          '`⏸️` | Song has been Paused because I was left alone!'
		'leave_resume':         '`▶️` | Song has been Resumed because someone joined!'
	}
}
