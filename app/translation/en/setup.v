module en

import libs.i18n

fn get_setup_translation() (string, i18n.TranslationData) {
	return 'setup', {
		'setup_queuemsg':         'Join a voice channel and play songs using name or URL in here!'
		'setup_playembed_author': 'No Song Is Currently Playing'
		'setup_author':           'Playing'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           'Volume • {0}% | Total Duration • {1}'
		'setup_content':          '**__Queue:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'status_create':          '**`📊` | Created Status Channel!**'
		'status_delete':          '**`📊` | Deleted Status Channel!**'
		'status_enable':          '`⚠️` | Status Channel already exists!'
		'status_null':            '`⚠️` | Status Channel not found!'
	}
}
