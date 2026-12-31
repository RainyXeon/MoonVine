module filter

import app.context
import libs.discord.core as discord
import libs.lunalink

pub fn new_television_command() context.Command {
	mut command := context.Command{
		name:              ['television']
		description:       'Turning on television filter'
		category:          'Filter'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}

	command.execute = television_execute
	return command
}

fn television_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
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

	if filter_mode.str() == 'television' {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_already', 'television'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.set_data('filter-mode', 'television')
	player.set_filters(lunalink.Filters{
		equalizer: [
			lunalink.EqualizerBand{ band: 0, gain: 0 },
			lunalink.EqualizerBand{ band: 1, gain: 0 },
			lunalink.EqualizerBand{ band: 2, gain: 0 },
			lunalink.EqualizerBand{ band: 3, gain: 0 },
			lunalink.EqualizerBand{ band: 4, gain: 0 },
			lunalink.EqualizerBand{ band: 5, gain: 0 },
			lunalink.EqualizerBand{ band: 6, gain: 0 },
			lunalink.EqualizerBand{ band: 7, gain: 0.65 },
			lunalink.EqualizerBand{ band: 8, gain: 0.65 },
			lunalink.EqualizerBand{ band: 9, gain: 0.65 },
			lunalink.EqualizerBand{ band: 10, gain: 0.65 },
			lunalink.EqualizerBand{ band: 11, gain: 0.65 },
			lunalink.EqualizerBand{ band: 12, gain: 0.65 },
			lunalink.EqualizerBand{ band: 13, gain: 0.65 },
		]
	})!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_on', 'television'))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
