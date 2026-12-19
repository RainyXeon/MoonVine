module ru

import mv_i18n

fn get_button_music_translation() (string, mv_i18n.TranslationData) {
	return 'button.music', {
		'queue_author':      '💾 {0}'
		'queue_description': '`📀` | Сейчас играет:\n**{0}** `[{1}]` • {2}\n\n`💤` | Очередь:**{3}**'
		'queue_footer':      'Страница • {0}/{1} | Общая очередь • {2} | Общая времени • {3}'
		// INFO: Pause
		'pause_msg':         '`⏸️` | **Пауза**!'
		'resume_msg':        '`▶️` | **Возобновление**!'
		// INFO: Skip
		'skip_msg':          '`⏭️` | **Пропущено**!'
		'skip_notfound':     '`⚠️` | Нет больше песни чтобы пропустить!'
		// INFO: Stop
		'stop_msg':          '`⏹️` | **Остановлено**!'
		// INFO: Volume
		'volup_msg':         '`🔊` | Изменено громкость на **{0}%**'
		'voldown_msg':       '`🔉` | Изменено громкость на **{0}%**'
		'volume_max':        '`⚠️` | Плеер уже на максимальной громкости!'
		'volume_min':        '`⚠️` | Плеер уже на минимальной громкости!'
		// INFO: Clear
		'clear_msg':         '`🗑️` | Очередь успешно **очищена**!'
		// INFO: Loop
		'loop_current':      '`🔁` | Повтор: **Песня**!'
		'loop_all':          '`🔁` | Повтор: **Очередь**!'
		'unloop_all':        '`❌` | Повтор: **Отключено**!'
		'loop_invalid':      '`⚠️` | Неверный режим повтора. Пожалуйста используйте {0}!'
		'loop_already':      '`⚠️` | Повтор уже выбран **{0}**!'
		// INFO: Previous
		'previous_msg':      '`⏮️` | Перемотаю к предыдущему **композицию**!'
		'previous_notfound': '`⚠️` | Предыдущая композиция не найден!'
		// INFO: Shuffle
		'shuffle_msg':       '🔀 Успешно перемешал очередь!'
		// INFO: All filter command!
		'filter_on':         '`✅` | {0} Фильтр теперь **включен**!'
		'filter_already':    '`⚠️` | {0} Фильтр уже **включен**!'
		// INFO: Reset command!
		'reset_on':          '`❌` | Фильтр **сброшен**!'
		'reset_already':     '`⚠️` | Фильтр уже **сброшена**!'
	}
}
