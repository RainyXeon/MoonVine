module pt

import mv_i18n

fn get_command_filter_translation() (string, mv_i18n.TranslationData) {
	return 'command.filter', {
		// INFO: Todos os comandos de filtro!
		'filter_on':       '`✅` | O filtro {0} está agora **ativado**!'
		'filter_already':  '`⚠️` | O filtro {0} já está **ativado**!'
		'filter_number':   '`⚠️` | Por favor, forneça um número válido!'
		'filter_greater':  '`⚠️` | O número deve ser maior que **0**!'
		'filter_less':     '`⚠️` | O número deve ser menor que **10**!'
		// INFO: Comando de Bassboost!
		'bassboost_set':   '`🎚️` | O Bassboost foi definido para **{0}dB**!'
		'bassboost_limit': '`⚠️` | Por favor, use um número entre **-10** e **10**!'
		// INFO: Comando de Equalizer!
		'eq_author':       'Equalizador'
		'eq_icon':         'https://i.pinimg.com/originals/cb/17/b8/cb17b80a942d7c317a35ff1324fae12f.gif'
		'eq_desc':         '`🎚️` | Existem **14 Bandas** que podem ser ajustadas de **-10** a **10**. Não é obrigatório definir todas elas!'
		'eq_field_title':  'Exemplo:'
		'eq_field_value':  '{0}eq 2 3 0 8 0 5 0 -5 0 0'
		'eq_footer':       'Resetar Equalizador • {0}eq reset'
		'eq_on':           '`🎚️` | O equalizador foi definido para **{0}**!'
		'eq_number':       '`⚠️` | Por favor, forneça um número válido!'
		'eq_greater':      '`⚠️` | O número deve ser maior que **-10**!'
		'eq_than':         '`⚠️` | O número deve ser menor que **10**!'
		// INFO: Comando de Pitch!
		'pitch_on':        '`🎚️` | O Pitch foi definido para **{0}**!'
		// INFO: Comando de Rate!
		'rate_on':         '`🎚️` | A Taxa foi definida para **{0}x**!'
		// INFO: Comando de Speed!
		'speed_on':        '`🎚️` | A Velocidade foi definida para **{0}x**!'
		// INFO: Comando de Reset!
		'reset_on':        '`❌` | O filtro foi **Resetado**!'
		'reset_already':   '`⚠️` | O filtro já foi **Resetado**!'
	}
}
