module utils

import context
import libs.discord
import database.models

pub fn new_prefix_command()  context.Command {
	mut command := context.Command{
		name:              ['prefix']
		description:       'Change the prefix for the bot'
		category:          'Utils'
		accessableby:      [context.AccessableBy.manager]
		usage:             '<input>'
		aliases:           ['setprefix']
		audio:             false
		player_check:      false
		using_interaction: false
		same_voice_check:  false
		options:           []
	}
	command.execute = prefix_execute
	return command
}

fn prefix_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	new_prefix := invocation.args[0] or { '' }

	if new_prefix.len == 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'prefix_arg'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	if new_prefix.len > 10 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'prefix_length'))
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

	is_new := set_guild_prefix(mut app, guild_id, new_prefix)!

	embed := discord.Embed{}
		.set_description(if is_new {
			app.i18n.get(invocation.language, 'command.utils', 'prefix_set', new_prefix)
		} else {
			app.i18n.get(invocation.language, 'command.utils', 'prefix_change', new_prefix)
		})
		.set_color(app.configs.bot.embed_color)!
	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}

fn set_guild_prefix(mut app context.App, guild_id string, new_prefix string) !bool {
	app.db.mutex.@lock()
	is_new := models.new_prefix_model(app.db.conn).set(guild_id, new_prefix)!
	app.db.mutex.unlock()
	app.cache.prefix.set(guild_id, new_prefix.clone())
	return is_new
}
