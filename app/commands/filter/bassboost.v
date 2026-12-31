module filter

import app.context
import libs.discord.core as discord
import libs.lunalink
import app.utils

pub fn new_bassboost_command() context.Command {
	mut command := context.Command{
		name:              ['bassboost']
		description:       'Turning on bassboost filter'
		category:          'Filter'
		accessableby:      [.member]
		usage:             '<number>'
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           [
			discord.ApplicationCommandOption{
				name:        'amount'
				description: 'The amount of the bassboost.'
				option_type: int(discord.ApplicationCommandOptionType.integer)
				min_value:   -10
				max_value:   10
				required:    false
			},
		]
	}

	command.execute = bassboost_execute
	return command
}

fn bassboost_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	value := invocation.args[0] or { '' }

	if value.len > 0 && !utils.is_double(value) {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_number'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	if value.len == 0 {
		player.set_data('filter-mode', 'bassboost')
		player.set_filters(lunalink.Filters{
			equalizer: [
				lunalink.EqualizerBand{ band: 0, gain: 0.1 },
				lunalink.EqualizerBand{ band: 1, gain: 0.1 },
				lunalink.EqualizerBand{ band: 2, gain: 0.05 },
				lunalink.EqualizerBand{ band: 3, gain: 0.05 },
				lunalink.EqualizerBand{ band: 4, gain: -0.05 },
				lunalink.EqualizerBand{ band: 5, gain: -0.05 },
				lunalink.EqualizerBand{ band: 6, gain: 0.0 },
				lunalink.EqualizerBand{ band: 7, gain: -0.05 },
				lunalink.EqualizerBand{ band: 8, gain: -0.05 },
				lunalink.EqualizerBand{ band: 9, gain: 0.0 },
				lunalink.EqualizerBand{ band: 10, gain: 0.05 },
				lunalink.EqualizerBand{ band: 11, gain: 0.05 },
				lunalink.EqualizerBand{ band: 12, gain: 0.1 },
				lunalink.EqualizerBand{ band: 13, gain: 0.1 },
			]
		})!

		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_on', 'Bassboost'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	num_val := value.f64()

	if num_val > 10 || num_val < -10 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'bassboost_limit'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.set_data('filter-mode', 'bassboost')
	player.set_filters(lunalink.Filters{
		equalizer: [
			lunalink.EqualizerBand{ band: 0, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 1, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 2, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 3, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 4, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 5, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 6, gain: num_val / 10 },
			lunalink.EqualizerBand{ band: 7, gain: 0 },
			lunalink.EqualizerBand{ band: 8, gain: 0 },
			lunalink.EqualizerBand{ band: 9, gain: 0 },
			lunalink.EqualizerBand{ band: 10, gain: 0 },
			lunalink.EqualizerBand{ band: 11, gain: 0 },
			lunalink.EqualizerBand{ band: 12, gain: 0 },
			lunalink.EqualizerBand{ band: 13, gain: 0 },
		]
	})!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.filter', 'bassboost_set', value))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
