module info

import context
import libs.discord

pub fn new_ping_command()  context.Command {
	mut command := context.Command{
		name:              ['ping']
		description:       'Shows the ping information of the Bot'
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
	command.execute = ping_execute
	return command
}

fn ping_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!
	ws_ping := app.client.gateway.ping()

	text := if ws_ping >= 0 {
		'${ws_ping}'
	} else {
		'(awaiting first heartbeat ACK)'
	}

	bot_username := if bot := app.client.users.me.get_cached() {
		bot.username
	} else {
		'unknown'
	}

	author_name := app.i18n.get(invocation.language, 'command.info', 'ping_title') + bot_username
	defer {
		unsafe {
			text.free()
			author_name.free()
		}
	}

	embed := discord.Embed{}
		.set_author(
			name: author_name
		)
		.set_description(app.i18n.get(invocation.language, 'command.info', 'ping_desc', text))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}
