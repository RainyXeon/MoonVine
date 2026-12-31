module filter

import app.context
import libs.discord.core as discord

pub fn new_earrape_command() context.Command {
	mut command := context.Command{
		name:              ['earrape']
		description:       'Turning on earrape filter'
		category:          'Filter'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}

	command.execute = earrape_execute
	return command
}

fn earrape_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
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

	if filter_mode.str() == 'earrape' {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_already', 'earrape'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.set_data('filter-mode', 'earrape')
	player.set_volume(500)!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_on', 'earrape'))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
