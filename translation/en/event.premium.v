module en

import libs.i18n

fn get_event_premium_translation() (string, i18n.TranslationData) {
	return 'event.premium', {
		'display_name': 'Display name'
		'username':     'Username'
		'createdAt':    'Created At'
		'redeemedAt':   'Redeemed At'
		'expiresAt':    'Expires At'
		'plan':         'Plan'
		'title':        '💫 New user just registered successfully premium!'
		'guild_title':  '💫 New guild just registered successfully premium!'
	}
}
