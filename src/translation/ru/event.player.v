module ru

import mv_i18n

fn get_event_player_translation() (string, mv_i18n.TranslationData) {
	return 'event.player', {
		// INFO: Playing event!
		'track_title':          'Начал играть'
		'track_icon':           'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'author_title':         '`✒️` | Автор:'
		'request_title':        '`👤` | Запросил:'
		'volume_title':         '`🔊` | Громкость:'
		'queue_title':          '`💾` | Длина очереди:'
		'duration_title':       '`🕒` | Длительность песни:'
		'total_duration_title': '`🕰️` | Длительность очереди:'
		'download_title':       '`⬇️` | Скачать:'
		// INFO: Same voice!
		'join_voice':           '`⚠️` | Вы находитесь не на том же голосовом канале!'
		// INFO: QueueEnd event!
		'queue_end_desc':       '`🔚` | Ой, очередь **закончился**!'
		// INFO: Song error!
		'error_desc':           '`⚠️` | Что то пошло не так с песней. Пропущена **песня**!'
		// INFO: Auto function!
		'player_end':           '`🛑` | Я вышел из <#{0}>, потому что в голосовом канале никого нет!'
		'leave_pause':          '`⏸️` | Песня была поставлена на паузу, потому что я остался один!'
		'leave_resume':         '`▶️` | Песня была возобновлена, потому что кто-то присоединился!'
	}
}
