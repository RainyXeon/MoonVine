module en

import mv_i18n

fn get_command_premium_translation() (string, mv_i18n.TranslationData) {
	return 'command.premium', {
		// INFO: Comando Generate!
		'gen_author':               'Generate Premium Code'
		'gen_desc':                 '`🔑` | **Code Created Successfully** `[{0}]`\n```\n{1}\n```\n`💰` | **Plan:** ***{2}***\n`📅` | **Expires At:** {3}'
		'gen_footer':               'Use • {0}redeem <code> to activate premium'
		'gen_success':              '`🔑` | Successfully generate redeem code, please check your DM'
		'gen_failed':               '`❌` | Generate redeem code failed, please check if your DM opened'
		// INFO: Comando Profile!
		'profile_author':           'Premium Profile'
		'profile_error_desc':       '`⚠️` | **{0}** is not a premium member!'
		'profile_desc':             '`👤` | **User:** `{0}`\n`💰` | **Plan:** `{1}`\n`📅` | **Expires At:** {2}'
		// INFO: Comando Guild Profile!
		'guild_profile_author':     'Premium Server Profile'
		'guild_profile_desc':       '`👤` | **Server:** `{0}`\n`💰` | **Plan:** `{1}`\n`📅` | **Expires At:** {2}'
		// INFO: Comando Redeem!
		'redeem_title':             'Redeem Premium'
		'redeem_desc':              '`💰` | **Plan:** `{0}`\n`📅` | **Expires At:** {1}'
		'redeem_already':           '`⚠️` | You are already a **Premium user**!'
		'redeem_invalid':           '`⚠️` | Invalid code. Please try again or use a valid code!'
		'redeem_invalid_mode':      '`⚠️` | Invalid premium activation type. Please specify `guild` or `user` only!'
		'redeem_already_guild':     '`⚠️` | This server already has **Premium**!'
		// INFO: Comando Remove!
		'remove_desc':              '`✅` | Successfully removed premium from {0}!'
		'remove_already':           '`⚠️` | {0} is already without premium!'
		'remove_no_params':         "`⚠️` | Please specify a **user's name** or **user's ID** to remove premium from!"
		'remove_404':               '`⚠️` | {0} is not a **premium member**!'
		// INFO: Comando Guild Remove!
		'guild_remove_desc':        '`✅` | Successfully removed premium from the server {0}!'
		'guild_remove_already':     "`⚠️` | {0}'s server is already without premium!"
		'guild_remove_no_params':   '`⚠️` | Please specify the **server ID** to remove premium from!'
		'guild_remove_404':         '`⚠️` | The server {0} is not a **premium server**!'
		// INFO: Comando Guild List
		'guild_list_title':         '💫 List of Premium Servers!'
		'guild_list_notnumber':     '`⚠️` | Only numbers are allowed for the page!'
		'guild_list_page_notfound': '`⚠️` | Only **{0} pages** are available!'
		// INFO: Comando User List
		'list_title':               '💫 List of Premium Users'
		'list_notnumber':           '`⚠️` | Only numbers are allowed for the page!'
		'list_page_notfound':       '`⚠️` | Only **{0} pages** are available!'
	}
}
