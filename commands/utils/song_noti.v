module utils

import context
import libs.discord
import database.models

pub fn new_song_noti_command()  context.Command {
	mut command := context.Command{
		name:              ['songnoti']
		description:       'Enable or disable the player control notifications'
		category:          'Utils'
		accessableby:      [context.AccessableBy.manager]
		usage:             '<input>'
		aliases:           ['setprefix']
		audio:             false
		player_check:      false
		using_interaction: false
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'type'
				description: 'Choose enable or disable'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
				choices:     [
					discord.ApplicationCommandOptionChoice{
						name:  'Enable'
						value: 'enable'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Disable'
						value: 'disable'
					},
				]
			},
		]
	}
	command.execute = song_noti_execute
	return command
}

fn song_noti_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	new_song_noti := invocation.args[0] or { '' }

	if new_song_noti !in ['enable', 'disable'] {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', '**enable** / **disable**!'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	guild_id := if invocation.guild_id != none {
		invocation.guild_id
	} else {
		return error('Invocation missing guild_id')
	}

	set_guild_song_noti(mut app, guild_id, (new_song_noti == 'enable'))!

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.utils', 'songnoti_set', new_song_noti))
		.set_color(app.configs.bot.embed_color)!
	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}

fn set_guild_song_noti(mut app context.App, guild_id string, new_song_noti bool) ! {
	app.db.mutex.@lock()
	models.new_song_noti_model(app.db.conn).set(guild_id, new_song_noti)!
	app.db.mutex.unlock()
	if new_song_noti {
		app.cache.songnoti.set(guild_id, true)
	} else {
		app.cache.songnoti.delete(guild_id)
	}
}
