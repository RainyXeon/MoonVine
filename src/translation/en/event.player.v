module en

import mv_i18n

fn get_event_player_translation() (string, mv_i18n.TranslationData) {
	return 'event.player', {
		// INFO: Playing event!
		'track_title':          'Started Playing'
		'track_icon':           'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'author_title':         '`✒️` | Author:'
		'request_title':        '`👤` | Requester:'
		'volume_title':         '`🔊` | Volume:'
		'queue_title':          '`💾` | Queue Length:'
		'duration_title':       '`🕒` | Song Duration:'
		'total_duration_title': '`🕰️` | Queue Duration:'
		'download_title':       '`⬇️` | Download:'
		// INFO: Same voice!
		'join_voice':           '`⚠️` | You are not in the same voice channel as me!'
		// INFO: QueueEnd event!
		'queue_end_desc':       '`🔚` | Song has been **Ended**!'
		// INFO: Song error!
		'error_desc':           '`⚠️` | Song has error. Skipped the **Song**!'
		// INFO: Auto function!
		'player_end':           '`🛑` | I left <#{0}> because there is no one in the voice channel!'
		'leave_pause':          '`⏸️` | Song has been Paused because I was left alone!'
		'leave_resume':         '`▶️` | Song has been Resumed because someone joined!'
	}
}
