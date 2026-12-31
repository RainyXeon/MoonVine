module filter

import app.context
import libs.discord.core as discord
import app.utils

fn gen_filter_option() []discord.ApplicationCommandOptionChoice {
	mut res := []discord.ApplicationCommandOptionChoice{}
	for filter_name in utils.filter_names {
		if filter_name == 'clear' { continue }
		res << discord.ApplicationCommandOptionChoice{
			name:  filter_name
			value: filter_name
		}
	}
	return res
}

pub fn new_filter_command() context.Command {
	mut command := context.Command{
		name:              ['filter']
		description:       'Turning on some built-in filter'
		category:          'Filter'
		accessableby:      [.member]
		usage:             '<filter_name>'
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           [
			discord.ApplicationCommandOption{
				name:        'name'
				description: 'The name of filter.'
				option_type: int(discord.ApplicationCommandOptionType.string)
				choices:     gen_filter_option()
				required:    true
			},
		]
	}

	command.execute = filter_execute
	return command
}

fn filter_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	value := invocation.args[0]

	if value.len == 0 || value !in utils.filter_names {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_avaliable', utils.filter_names.len.str(), utils.filter_names.join(', ')))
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

	filter_mode := player.get_data('filter-mode') or { 'clear' }

	if filter_mode !is string {
		return error('filter-mode return data not a string')
	}

	if filter_mode == value {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_already', filter_mode))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.set_data('filter-mode', value)

	filter_data := utils.get_filter(value) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_avaliable', utils.filter_names.len.str(), utils.filter_names.join(', ')))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	player.set_filters(filter_data)!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.filter', 'filter_on', value.str()))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
