module en

import mv_i18n

fn get_command_filter_translation() (string, mv_i18n.TranslationData) {
	return 'command.filter', {
		// INFO: All filter command!
		'filter_on':        '`✅` | {0} filter is now **enable**!'
		'filter_already':   '`⚠️` | {0} filter is already **enabled**!'
		'filter_number':    '`⚠️` | Please provide a valid number!'
		'filter_greater':   '`⚠️` | Number must be greater than **0**!'
		'filter_less':      '`⚠️` | Number must be lesser than **10**!'
		'filter_avaliable': "### `❌` | You must type in the correct filter name. Here's all avaliable filter [{0}]\n`{1}`"
		// INFO: Bassboost command!
		'bassboost_set':    '`🎚️` | Bassboost has been set to **{0}dB**!'
		'bassboost_limit':  '`⚠️` | Please use a number between **-10** and **10**!'
		// INFO: Equalizer command!
		'eq_author':        'Equalizer'
		'eq_icon':          'https://i.pinimg.com/originals/cb/17/b8/cb17b80a942d7c317a35ff1324fae12f.gif'
		'eq_desc':          '`🎚️` | There are **14 Bands** that can be set from **-10** to **10**. It is not mandatory to set all of them!'
		'eq_field_title':   'Example:'
		'eq_field_value':   '{0}eq 2 3 0 8 0 5 0 -5 0 0'
		'eq_footer':        'Reset Equalizer • {0}eq reset'
		'eq_on':            '`🎚️` | Equalizer has been set to **{0}**!'
		'eq_number':        '`⚠️` | Please provide a valid number!'
		'eq_greater':       '`⚠️` | Number must be greater than **-10**!'
		'eq_than':          '`⚠️` | Number must be lesser than **10**!'
		// INFO: Pitch command!
		'pitch_on':         '`🎚️` | Pitch has been set to **{0}**!'
		// INFO: Rate command!
		'rate_on':          '`🎚️` | Rate has been set to **{0}x**!'
		// INFO: Speed command!
		'speed_on':         '`🎚️` | Speed has been set to **{0}x**!'
		// INFO: Reset command!
		'reset_on':         '`❌` | Filter has been **Reset**!'
		'reset_already':    '`⚠️` | Filter has already been **Reset**!'
	}
}
