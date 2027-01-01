module filter

import app.context
import libs.discord.core as discord
import libs.lunalink
import app.utils

pub fn new_equalizer_command() context.Command {
	mut command := context.Command{
		name:              ['equalizer']
		description:       'Custom Equalizer!'
		category:          'Filter'
		accessableby:      [.member]
		usage:             '<number>'
		aliases:           ['eq']
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           [
			discord.ApplicationCommandOption{
				name:        'bands'
				description: 'Number of bands to use (max 14 bands.)'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    false
			},
		]
	}

	command.execute = equalizer_execute
	return command
}

fn equalizer_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	// Note: In JS, `handler.args[0]` only holds the first space-separated token for prefix commands,
	// whereas slash commands pass the full string. Joining args handles both cleanly.
	value := invocation.args.join(' ').trim_space()

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'common', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	// Help / info embed when no arguments are provided
	if value.len == 0 {
		embed := discord.Embed{}
			.set_author(discord.EmbedAuthorParams{
				name:     app.i18n.get(invocation.language, 'filters', 'eq_author')
				icon_url: app.i18n.get(invocation.language, 'filters', 'eq_icon')
			})
			.set_color(app.configs.bot.embed_color)
			.set_description(app.i18n.get(invocation.language, 'filters', 'eq_desc'))
			.add_field(
				app.i18n.get(invocation.language, 'filters', 'eq_field_title'),
				app.i18n.get(invocation.language, 'filters', 'eq_field_value', invocation.prefix),
				false
			)
			.set_footer(discord.EmbedFooterParams{
				text: app.i18n.get(invocation.language, 'filters', 'eq_footer', invocation.prefix)
			})

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	// Reset / turn off equalizer
	if value == 'off' || value == 'reset' {
		player.set_data('filter-mode', 'clear')
		player.set_filters(lunalink.Filters{})!

		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'filters', 'filter_on', 'clear'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	// Split by spaces (ignoring multiple consecutive spaces)
	raw_bands := value.split(' ').filter(it.len > 0)

	mut eq_bands := []lunalink.EqualizerBand{}
	mut bands_str := ''

	for i, band_val in raw_bands {
		if i > 13 {
			break
		}

		if !utils.is_double(band_val) {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'common', 'number_invalid'))
				.set_color(app.configs.bot.embed_color)

			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}

		num_val := band_val.f64()

		if num_val > 10 {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'filters', 'filter_less'))
				.set_color(app.configs.bot.embed_color)

			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}

		if num_val < -10 {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'filters', 'eq_greater'))
				.set_color(app.configs.bot.embed_color)

			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}

		eq_bands << lunalink.EqualizerBand{
			band: i
			gain: num_val / 10
		}
		bands_str += '${band_val} '
	}

	player.set_filters(lunalink.Filters{
		equalizer: eq_bands
	})!
	player.set_data('filter-mode', 'equalizer')

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'filters', 'eq_on', bands_str.trim_space()))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
