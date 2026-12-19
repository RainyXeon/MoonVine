module en

import mv_i18n

fn get_event_setup_translation() (string, mv_i18n.TranslationData) {
	return 'event.setup', {
		// INFO: Setup handler!
		'setup_queuemsg':         'Join a voice channel and play songs using name or URL in here!'
		'setup_playembed_author': 'No Song Is Currently Playing'
		// INFO: Update handler!
		'setup_author':           'Playing'
		'setup_author_icon':      'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'setup_desc':             '**{0}** `[{1}]` • {2}'
		'setup_footer':           'Volume • {0}% | Total Duration • {1}'
		'setup_content':          '**__Queue:__**'
		'setup_content_queue':    '`{0}.` **{1}** `[{2}]` • {3}'
		'setup_content_empty':    'Join a voice channel and play songs using name or URL in here!'
		// INFO: Status command!
		'status_create':          '**`📊` | Created Status Channel!**'
		'status_delete':          '**`📊` | Deleted Status Channel!**'
		'status_enable':          '`⚠️` | Status Channel already exists!'
		'status_null':            '`⚠️` | Status Channel not found!'
		// INFO: Play!
		'play_track':             '`💾` | Queued **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | Queued **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':            '`💾` | Queued **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | Please provide a valid song name or URL!'
		'play_match':             '`⚠️` | Song not found!'
		'play_emoji':             '`⚠️` | You can not play songs using emoji!'
	}
}
