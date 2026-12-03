module info

import context
import libs.discord
import libs.pretty_ms

pub fn new_uptime_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['uptime']
		description:       'Shows the uptime information of the Bot'
		category:          'Info'
		accessableby:      [context.AccessableBy.member]
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           []
	}
	command.execute = uptime_execute
	return command.name.join('-'), command
}

fn uptime_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	elapsed := app.uptime.elapsed().milliseconds()

	bot_username := if app.client.users.me.cached != none {
		app.client.users.me.cached.username
	} else {
		'unknown'
	}

	embed := discord.Embed{}
		.set_title(app.i18n.get(invocation.language, 'command.info', 'uptime_title') + bot_username)
		.set_description(app.i18n.get(invocation.language, 'command.info', 'uptime_desc', pretty_ms.pretty_milliseconds(elapsed) or { 'unknown' }))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
