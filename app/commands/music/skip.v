module music

import app.context
import libs.discord.core as discord

pub fn new_skip_command() context.Command {
	mut command := context.Command{
		name:              ['skip']
		description:       'Skip the music!'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}
	command.execute = skip_execute
	return command
}

fn skip_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	autoplay := if _ := player.get_data('autoplay') { true } else { false }

	if player.queue().len() == 0 && !autoplay {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.music', 'skip_notfound'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	} else {
		player.skip()!
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.music', 'skip_msg'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}
}
