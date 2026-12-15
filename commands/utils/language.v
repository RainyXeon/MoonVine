module utils

import context
import libs.discord
import database.models

pub fn new_language_command()  context.Command {
	mut command := context.Command{
		name:              ['language']
		description:       'Change the language for the bot'
		category:          'Utils'
		accessableby:      [context.AccessableBy.manager]
		usage:             '<language>'
		aliases:           ['lang']
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'language'
				description: 'The new language'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
			},
		]
	}
	command.execute = language_execute
	return command
}

fn language_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	new_language := invocation.args[0] or { '' }

	if new_language.len == 0 || !app.i18n.has_locale(new_language) {
		mut locales := app.i18n.get_locales()
		locales_str := locales.join(', ')
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'provide_lang', locales_str))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe {
				locales.free()
				locales_str.free()
				(&array(&embeds)).free()
			}
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	guild_id := if invocation.guild_id != none {
		invocation.guild_id
	} else {
		return error('Invocation missing guild_id')
	}

	is_new := set_guild_language(mut app, guild_id, new_language)!

	embed := discord.Embed{}
		.set_description(if is_new {
			app.i18n.get(invocation.language, 'command.utils', 'lang_set', new_language)
		} else {
			app.i18n.get(invocation.language, 'command.utils', 'lang_change', new_language)
		})
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}

fn set_guild_language(mut app context.App, guild_id string, new_language string) !bool {
	app.db.mutex.@lock()
	is_new := models.new_language_model(app.db.conn).set(guild_id, new_language)!
	app.db.mutex.unlock()
	app.cache.language.set(guild_id, new_language.clone())
	return is_new
}
