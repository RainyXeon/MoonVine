module music

import app.context
import libs.discord.core as discord

pub fn new_skipto_command() context.Command {
	mut command := context.Command{
		name:              ['skipto']
		description:       'Skip to a specific position!'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           ['sk']
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           [
			discord.ApplicationCommandOption{
				name:        'position'
				description: 'The position of the song.'
				option_type: int(discord.ApplicationCommandOptionType.number)
				required:    true
			},
		]
	}
	command.execute = skipto_execute
	return command
}

fn skipto_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'common', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	value := invocation.args[0] or { '' }

	if value.len == 0 || !value.is_int() || value.int() <= 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'common', 'number_invalid'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	get_position := value.int() - 1

	player.skip_to(get_position) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'music', 'skip_notfound'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'music', 'skip_msg'))
		.set_color(app.configs.bot.embed_color)
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
