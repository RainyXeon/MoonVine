module ru

import mv_i18n

fn get_command_music_translation() (string, mv_i18n.TranslationData) {
	return 'command.music', {
		// INFO: Autoplay command!
		'autoplay_on':          '`✅` | Автомузыка **включена**!'
		'autoplay_off':         '`❌` | Автомузыка **отключена**!'
		'autoplay_already':     '`⚠️` | Автомузыка уже установлен на **{0}**!'
		// INFO: ClearQueue command!
		'clearqueue_msg':       '`🗑️` | Очередь успешно **очищена**!'
		// INFO: Forward command!
		'forward_msg':          '`⏩` | Перемотана на `{0}`'
		'forward_beyond':       '`⚠️` | Песня подходит к концу. Вы не сможете перемотать дальше!'
		// INFO: Join command!
		'join_msg':             '`🔊` | Вошел {0}'
		'join_voice':           '`⚠️` | Чтобы использовать эту команду, вы должны находиться в голосовом канале!'
		'join_already':         '`⚠️` | Я уже в {0}'
		// INFO: Stop command!
		'stop_msg':             '`⏹️` | **Остановлено**!'
		// INFO: Loop command!
		'loop_current':         '`🔁` | Повтор: **Песня**!'
		'loop_all':             '`🔁` | Повтор: **Очередь**!'
		'unloop_all':           '`❌` | Повтор: **Отключено**!'
		'loop_invalid':         '`⚠️` | Неверный режим повтора. Пожалуйста используйте {0}!'
		'loop_already':         '`⚠️` | Повтор уже выбран **{0}**!'
		// INFO: Lyrics command!
		'lyrics_title':         '📜 {0}'
		'lyrics_notfound':      '`⚠️` | Текст не найдены!'
		'lyrics_toolong':       '`⚠️` | Тексты песен слишком длинные для отображения!'
		// INFO: Nowplaying command!
		'np_icon':              'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'np_title':             'Сейчас играет'
		'np_current_duration':  '`⏰` | Текущая: `[{0} / {1}]`'
		// INFO: Pause command!
		'pause_msg':            '`⏸️` | **Пауза**!'
		// INFO: Play command!
		'play_track':           '`💾` | Добавлена **{0}** `{1}` • {2}'
		'play_playlist':        '`💾` | Добавлена **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':          '`💾` | Добавлена **{0}** `{1}` • {2}'
		'play_arg':             '`⚠️` | Пожалуйста, укажите правильное название песни или URL-адрес!'
		'play_match':           '`⚠️` | Такая песня не найдена!'
		'play_emoji':           '`⚠️` | Вы не можете воспроизводить песни с помощью эмодзи!'
		// INFO: File command!
		'file_notfound':        '`⚠️` | Пожалуйста, укажите действительный файл!'
		'play_invalid_file':    '`⚠️` | Неверный тип файла. Пожалуйста, используйте **mp3** или **ogg**!'
		'play_warning_file':    '`⚠️` | Я не смог определить тип файла. Пожалуйста, используйте **mp3** или **ogg**!'
		// INFO: Previous command!
		'previous_msg':         '`⏮️` | Перемотаю к предыдущему **композицию**!'
		'previous_notfound':    '`⚠️` | Предыдущая композиция не найден!'
		// INFO: Queue command!
		'queue_author':         '💾 {0}'
		'queue_description':    '`📀` | Сейчас играет:\n**{0}** `[{1}]` • {2}\n\n`💤` | Очередь:**{3}**'
		'queue_footer':         'Страница • {0}/{1} | Общая очередь • {2} | Общая времени • {3}'
		'queue_notnumber':      '`⚠️` | Укажите номер страницы!'
		'queue_page_notfound':  '`⚠️` | Здесь только **{0} страницы**!'
		// INFO: Replay command!
		'replay_msg':           '`🔄` | **Перемотано к `0:00`**!'
		// INFO: Resume command!
		'resume_msg':           '`▶️` | **Возобновление**!'
		// INFO: Rewind command!
		'rewind_msg':           '`⏪` | Перемотана на `{0}`'
		'rewind_beyond':        '`⚠️` | Песня только началась. Вы не можете перемотать назад!'
		// INFO: RemoveTrack command!
		'removetrack_desc':     '`🗑️` | Удалена **{0}** `{1}` • {2}'
		'removetrack_already':  '`⚠️` | Я не могу удалить песню, которая уже играет!'
		'removetrack_notfound': '`⚠️` | Такая песня не найдена!'
		// INFO: Seek command!
		'seek_msg':             '`➿` | Перемотана на `{0}`'
		'seek_beyond':          '`⚠️` | Вы не можете перемотать на конце!'
		'seek_invalid':         '`⚠️` | Недопустимая время. Пожалуйста, используйте действительную временную метку. Пример: **1:30**!'
		// INFO: Shuffle command!
		'shuffle_msg':          '🔀 Успешно перемешал очередь!'
		// INFO: Skip command!
		'skip_msg':             '`⏭️` | **Пропущено**!'
		'skip_notfound':        '`⚠️` | Нет больше песни чтобы пропустить!'
		// INFO: Volume command!
		'volume_msg':           '`🔊` | Громкость установлен на **{0}%**'
		'volume_invalid':       '`⚠️` | Неверный громкость. Пожалуйста используйте от **1** до **100**!'
		// INFO: RemoveTrack command!
		'insert_desc':          '`➕` | Вставлено **{0}** `{1}` • {2}'
		'insert_already':       '`⚠️` | Я не могу вставить песню, которая уже играет!'
		'insert_notfound':      '`⚠️` | Такая песня не найдена!'
	}
}
