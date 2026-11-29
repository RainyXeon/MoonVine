module info

import context
import libs.discord

pub fn new_ping_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['ping']
		description:       'Shows the ping information of the Bot'
		category:          'info'
		accessableby:      context.AccessableBy.member
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
	}
	command.execute = ping_execute
	return command.name.join('-'), command
}

fn ping_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply() or { return err }
	ws_ping := app.client.gateway.ping()

	text := if ws_ping >= 0 {
		'${ws_ping}'
	} else {
		'(awaiting first heartbeat ACK)'
	}

	bot_username := if app.client.users.me.cached != none {
		app.client.users.me.cached.username
	} else {
		"unknown"
	}

	embed := discord.Embed{}
		.set_author(
			name: app.i18n.get(invocation.language, 'command.info', 'ping_title') + bot_username
		)
		.set_description(app.i18n.get(invocation.language, 'command.info', 'ping_desc', text))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color) or {
		return err
	}

	invocation.edit_reply(discord.EditMessageParams{ content: '', embeds: [embed] }) or {
		return err
	}
	return true
}
