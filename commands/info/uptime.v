module info

import context
import libs.discord
import libs.pretty_ms

pub fn new_uptime_command()  context.Command {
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
	return command
}

fn uptime_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	elapsed := app.uptime.elapsed().milliseconds()

	bot_username := if bot := app.client.users.me.get_cached() {
		bot.username
	} else {
		'unknown'
	}

	title := app.i18n.get(invocation.language, 'command.info', 'uptime_title') + bot_username
	pretty_uptime := pretty_ms.pretty_milliseconds(elapsed) or { 'unknown' }
	defer {
		unsafe {
			title.free()
			pretty_uptime.free()
		}
	}

	embed := discord.Embed{}
		.set_title(title)
		.set_description(app.i18n.get(invocation.language, 'command.info', 'uptime_desc', pretty_uptime))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}
