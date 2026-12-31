module filter

import app.context
import libs.discord.core as discord
import libs.lunalink
import app.utils

pub fn new_speed_command() context.Command {
	mut command := context.Command{
		name:              ['speed']
		description:       'Sets the speed of the song'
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
				description: 'The amount of the speed.'
				option_type: int(discord.ApplicationCommandOptionType.integer)
				min_value:   0
				max_value:   10
				required:    true
			},
		]
	}

	command.execute = speed_execute
	return command
}

fn speed_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	value := invocation.args[0] or { '' }

	if value.len == 0 || !utils.is_double(value) {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'number_invalid'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	num_val := value.f64()

	if num_val > 10 || num_val < 0 {
		text := if num_val > 10 { 'filter_less' } else { 'filter_greater' }
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', text))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.set_data('filter-mode', 'speed')
	player.set_filters(lunalink.Filters{
		timescale: lunalink.Timescale{
			speed: num_val
		}
	})!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.filter', 'speed_on', num_val.str()))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
