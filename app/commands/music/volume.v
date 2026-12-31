module music

import app.context
import libs.discord.core as discord

pub fn new_volume_command() context.Command {
	mut command := context.Command{
		name:              ['volume']
		description:       'Adjusts the volume of the bot.'
		category:          'Music'
		accessableby:      [.member]
		usage:             '<number>'
		aliases:           ['vol']
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           [
			discord.ApplicationCommandOption{
				name:        'amount'
				description: 'The amount of volume to set the bot to.'
				option_type: int(discord.ApplicationCommandOptionType.number)
				min_value:   1
				max_value:   100
				required:    true
			},
		]
	}
	command.execute = volume_execute
	return command
}

fn volume_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	value := int(invocation.args[0] or { '-1' }.int())

	if value <= 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'number_invalid'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	if value <= 0 || value > 100 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.music', 'volume_invalid'))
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

	player.set_volume(value)!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.music', 'volume_msg', value.str()))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
