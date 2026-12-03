module owner

import context
import libs.discord

pub fn new_shutdown_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['shutdown']
		description:       'Shuts down the client!'
		category:          'Owner'
		accessableby:      [context.AccessableBy.owner]
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           []
	}
	command.execute = shutdown_execute
	return command.name.join('-'), command
}

fn shutdown_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	bot_avatar := if app.client.users.me.cached != none {
		app.client.users.me.cached.avatar or { '' }
	} else {
		'unknown'
	}

	bot_id := if app.client.users.me.cached != none {
		app.client.users.me.cached.id
	} else {
		'unknown'
	}

	bot_username := if app.client.users.me.cached != none {
		app.client.users.me.cached.username
	} else {
		'unknown'
	}

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.utils', 'restart_msg'))
		.set_footer(discord.EmbedFooterParams{
			text:     bot_username
			icon_url: discord.display_avatar_url(bot_id, bot_avatar)
		})
		.set_color(app.configs.bot.embed_color)!

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	exit(0)

	return true
}
