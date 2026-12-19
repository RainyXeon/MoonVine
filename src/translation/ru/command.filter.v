module ru

import mv_i18n

fn get_command_filter_translation() (string, mv_i18n.TranslationData) {
	return 'command.filter', {
		// INFO: All filter command!
		'filter_on':       '`✅` | {0} Фильтр теперь **включен**!'
		'filter_already':  '`⚠️` | {0} Фильтр уже **включен**!'
		'filter_number':   '`⚠️` | Пожалуйста, укажите число!'
		'filter_greater':  '`⚠️` | Число должен быть выше от **0**!'
		'filter_less':     '`⚠️` | Число должен быть ниже до **10**!'
		// INFO: Bassboost command!
		'bassboost_set':   '`🎚️` | Bassboost установлен на **{0}dB**!'
		'bassboost_limit': '`⚠️` | Пожалуйста, укажите число от **-10** до **10**!'
		// INFO: Equalizer command!
		'eq_author':       'Эквалайзер'
		'eq_icon':         'https://i.pinimg.com/originals/cb/17/b8/cb17b80a942d7c317a35ff1324fae12f.gif'
		'eq_desc':         '`🎚️` | Существует **14 диапазонов**, которые можно установить от **-10** до **10**. Не обязательно устанавливать их все!'
		'eq_field_title':  'Пример:'
		'eq_field_value':  '{0}eq 2 3 0 8 0 5 0 -5 0 0'
		'eq_footer':       'Сброс эквалайзера • {0}eq reset'
		'eq_on':           '`🎚️` | Эквалайзер настроен на **{0}**!'
		'eq_number':       '`⚠️` | Пожалуйста, укажите число!'
		'eq_greater':      '`⚠️` | Число должен быть выше от **-10**!'
		'eq_than':         '`⚠️` | Число должен быть ниже до **10**!'
		// INFO: Pitch command!
		'pitch_on':        '`🎚️` | Высота тона установлена на **{0}**!'
		// INFO: Rate command!
		'rate_on':         '`🎚️` | Рейт установлена на **{0}x**!'
		// INFO: Speed command!
		'speed_on':        '`🎚️` | Скорость установлена на **{0}x**!'
		// INFO: Reset command!
		'reset_on':        '`❌` | Фильтр **сброшен**!'
		'reset_already':   '`⚠️` | Фильтр уже **сброшена**!'
	}
}
