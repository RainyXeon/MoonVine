module music

import app.context
import libs.discord.core as discord
import app.utils

pub fn new_join_command() context.Command {
	mut command := context.Command{
		name:              ['join']
		description:       'Make the bot join the voice channel.'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  false
		options:           []
	}
	command.execute = join_execute
	return command
}

fn join_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }
	user_vc := utils.get_user_voice_channel_id(mut app.client, guild_id, invocation.user.id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.music', 'join_voice'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	_, user_same_voice := utils.check_user_voice(mut app.client, guild_id, invocation.user.id)

	if _ := app.lunalink.get_player(guild_id) {
		msg := if !user_same_voice {
			app.i18n.get(invocation.language, 'error', 'no_same_voice')
		} else {
			app.i18n.get(invocation.language, 'command.music', 'join_already', '<#${user_vc}>')
		}
		embed := discord.Embed{}
			.set_description(msg)
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	if user_same_voice {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.music', 'join_already', '<#${user_vc}>'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	guild := app.client.guilds.fetch(guild_id)!
	guild.set_voice_state(discord.UpdateVoiceStateParams{
		channel_id: user_vc
		self_deaf:  true
	})!

	mut player := app.lunalink.create_player(guild_id, '') or {
		app.log_error('${err}')

		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_node'))
			.set_color(app.configs.bot.embed_color)
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}
	player.set_data('text_id', invocation.channel_id)
	player.set_volume(app.configs.player.default_volume)!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.music', 'join_msg', '<#${user_vc}>'))
		.set_color(app.configs.bot.embed_color)
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!

	return true
}
