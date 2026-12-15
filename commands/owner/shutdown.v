module owner

import context
import libs.discord

pub fn new_shutdown_command()  context.Command {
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
	return command
}

fn shutdown_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	bot_id, bot_username, bot_avatar := if bot := app.client.users.me.get_cached() {
		bot.id, bot.username, bot.avatar or { 'unknown' }
	} else {
		'unknown', 'unknown', 'unknown'
	}

	avatar_url := discord.display_avatar_url(bot_id, bot_avatar)
	defer {
		unsafe { avatar_url.free() }
	}

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.utils', 'restart_msg'))
		.set_footer(discord.EmbedFooterParams{
			text:     bot_username
			icon_url: avatar_url
		})
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	unsafe {
		(&array(&embeds)).free()
		invocation.free()
		app.free()
	}
	exit(0)

	return true
}
