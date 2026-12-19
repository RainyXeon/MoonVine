module ru

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Setup handler!
		'setup_queuemsg':         'Присоединяйтесь к голосовому каналу и включайте песни, используя имя или URL здесь!'
		'setup_playembed_author': 'В данный момент не играет песни'
		// INFO: Update handler!
		'setup_author':           'Играет'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           'Громкость • {0}% | Общая времени • {1}'
		'setup_content':          '**__Очередь:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    'Присоединяйтесь к голосовому каналу и включайте песни, используя имя или URL здесь!'
		// INFO: Status command!
		'status_create':          '**`📊` | Создана Статус Канал!**'
		'status_delete':          '**`📊` | Удалена Статус Канал!**'
		'status_enable':          '`⚠️` | Статус Канал уже существует!'
		'status_null':            '`⚠️` | Статус Канал не найдена!'
		// INFO: Play!
		'play_track':             '`💾` | Добавлено **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | Добавлено **{0}** `{1}` • (**{2} Песен**) • {3}'
		'play_result':            '`💾` | Добавлено **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | Пожалуйста, укажите правильное название песни или URL-адрес!'
		'play_match':             '`⚠️` | Такая песня не найдена!'
		'play_emoji':             '`⚠️` | Вы не можете воспроизводить песни с помощью эмодзи!'
	}
}
