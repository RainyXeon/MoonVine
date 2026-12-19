module es

import mv_i18n

fn get_command_filter_translation() (string, mv_i18n.TranslationData) {
	return 'command.filter', {
		// INFO: All filter command!
		'filter_on':       '`✅` | ¡El filtro {0} ya está **habilitado**!'
		'filter_already':  '`⚠️` | ¡El filtro {0} ya está **habilitado**!'
		'filter_number':   '`⚠️` | ¡Por favor, introduce un número válido!'
		'filter_greater':  '`⚠️` | ¡El número debe ser mayor que **0**!'
		'filter_less':     '`⚠️` | ¡El número debe ser menor que **10**!'
		// INFO: Bassboost command!
		'bassboost_set':   '`🎚️` | ¡Bassboost se ha establecido a **{0}dB**!'
		'bassboost_limit': '`⚠️` | ¡Por favor, usa un número entre **-10** y **10**!'
		// INFO: Equalizer command!
		'eq_author':       'Ecualizador'
		'eq_icon':         'https://i.pinimg.com/originals/cb/17/b8/cb17b80a942d7c317a35ff1324fae12f.gif'
		'eq_desc':         '`🎚️` | Hay **14 bandas** que pueden establecerse de **-10** a **10**. ¡No es obligatorio establecerlas todas!'
		'eq_field_title':  'Ejemplo:'
		'eq_field_value':  '{0}eq 2 3 0 8 0 5 0 -5 0 0'
		'eq_footer':       'Restablecer ecualizador: {0}eq reset'
		'eq_on':           '`🎚️` | ¡El ecualizador ha sido configurado a **{0}**!'
		'eq_number':       '`⚠️` | ¡Por favor, introduce un número válido!'
		'eq_greater':      '`⚠️` | ¡El número debe ser mayor que **-10**!'
		'eq_than':         '`⚠️` | ¡El número debe ser menor que **10**!'
		// INFO: Pitch command!
		'pitch_on':        '`🎚️` | ¡El tono ha sido establecido a **{0}**!'
		// INFO: Rate command!
		'rate_on':         '`🎚️` | ¡La tasa se ha establecido en **{0}x**!'
		// INFO: Speed command!
		'speed_on':        '`🎚️` | ¡La velocidad se ha establecido en **{0}x**!'
		// INFO: Reset command!
		'reset_on':        '`❌` | ¡El filtro ha sido **Restablecido**!'
		'reset_already':   '`⚠️` | ¡El filtro ya ha sido **reiniciado**!'
	}
}
