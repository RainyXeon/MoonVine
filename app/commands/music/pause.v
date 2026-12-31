module music

import app.context
import libs.discord.core as discord

pub fn new_pause_command() context.Command {
	mut command := context.Command{
		name:              ['pause']
		description:       'Pause the music!'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}
	command.execute = pause_execute
	return command
}

fn pause_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.pause(true)!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.music', 'pause_msg'))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
