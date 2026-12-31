module en

import libs.i18n

fn get_error_translation() (string, i18n.TranslationData) {
	return 'error', {
		// INFO: Invalid Number
		'number_invalid':        '`⚠️` | Please provide a valid number!'
		// INFO: Execute when invalid
		'no_node':               '`⚠️` | No Lavalink server was found. Please try again after **5 Minutes**!'
		// INFO: No song is currently playing!
		'no_player':             '`⚠️` | No song is currently playing!'
		// INFO: Need to join voice & same voice to use command!
		'no_in_voice':           '`⚠️` | You are not in a voice channel!'
		'no_same_voice':         '`⚠️` | You are not in the same voice channel as me!'
		// INFO: No permission!
		'user_no_perms':         '`⚠️` | You do not have **{0}** permission to execute this command!'
		'no_perms':              '`⚠️` | I do not have **{0}** permission to execute this command!'
		'no_perms_channel':      '`⚠️` | I do not have **{0}** permission in <#{1}> to execute this command!'
		// INFO: Getting error!
		'unexpected_error':      '`⚠️` | Something went wrong. Please try again later! Log: {0}'
		// INFO: Client owner!
		'owner_only':            '`⚠️` | You are not my **Owner**!'
		// INFO: No premium Event!
		'no_premium_author':     'Premium'
		'no_premium_desc':       '`⚠️` | You are not a Premium user!'
		'no_guild_premium_desc': '`⚠️` | You are not in a premium guild!'
		// INFO: Rate limit!
		'ratelimit':             '`⚠️` | You are performing actions too quickly. Please wait for **{0} Seconds**!'
		// INFO: Missing args
		'arg_error':             '`⚠️` | Invalid argument. Please use {0}'
		'arg_missing':           '`⚠️` | Missing required arguments. Please check command usage in `/help <command_name>`'
		// INFO: Top.gg error
		'topgg_error_author':    '❌ | Top.gg error'
		'topgg_error_desc':      'An exception occurred while checking your vote on top.gg, this may be because Top.gg is down. Please try again after 5-10 minutes.'
		'topgg_vote_author':     "❌ | You haven't voted yet"
		'topgg_vote_desc':       'To use this command, you have to vote this bot!'
		'topgg_vote_button':     'Click here to vote!'
		// INFO: Blacklist error
		'bl_user':               '`❌` | You have been blocked by <@{0}>, please contact the owner to resolve'
		'bl_guild':              '`❌` | This server has been blocked by <@{0}>, please contact the owner to resolve or use another server'
	}
}
