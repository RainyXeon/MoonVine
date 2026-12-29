module music

import app.context
import libs.discord.core as discord
import app.database.models

pub fn new_leave_command() context.Command {
	mut command := context.Command{
		name:              ['stop']
		description:       'Stop music and make the bot leave the voice channel.'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}
	command.execute = leave_execute
	return command
}

fn leave_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	is_247 := if _ := models.new_autoreconnect_model(app.db.conn).get(guild_id) {
		true
	} else {
		false
	}

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	if is_247 {
		player.reset()!
	} else {
		app.lunalink.destroy_player(guild_id)!
		guild := app.client.guilds.fetch(guild_id)!
		guild.set_voice_state(discord.UpdateVoiceStateParams{
			channel_id: none
		})!
	}

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.music', 'stop_msg'))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
