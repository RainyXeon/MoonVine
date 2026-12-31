module filter

import app.context
import libs.discord.core as discord

pub fn new_reset_command() context.Command {
	mut command := context.Command{
		name:              ['reset']
		description:       'Reset filter'
		category:          'Filter'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}

	command.execute = reset_execute
	return command
}

fn reset_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	filter_mode := player.get_data('filter-mode') or { 'clear' }

	if filter_mode.str() == 'clear' {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'reset_already'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.delete_data('filter-mode')
	player.set_volume(app.configs.player.default_volume)!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.filter', 'reset_on'))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
