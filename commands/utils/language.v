module utils

import context
import libs.discord
import models

pub fn new_language_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['language']
		description:       'Change the language for the bot'
		category:          'Utils'
		accessableby:      context.AccessableBy.manager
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
	return command.name.join('-'), command
}

fn language_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	new_language := invocation.args[0] or { '' }

	if new_language.len == 0 || !app.i18n.has_locale(new_language) {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language,  'command.utils', 'provide_lang', app.i18n.get_locales().join(', ')))
			.set_color(app.configs.bot.embed_color)!

		invocation.edit_reply(discord.EditMessageParams{ content: '', embeds: [embed] })!
		return true
	}

	guild_id := if invocation.guild_id != none {
		invocation.guild_id
	} else {
		return error('Invocation missing guild_id')
	}

	mut is_new := false

	models.Language{}.get(app.db.conn, guild_id) or {
		is_new = true
		models.Language{}
	}

	models.Language{}.set(app.db.conn, guild_id, new_language)!

	embed := discord.Embed{}
		.set_description(if is_new {
			app.i18n.get(invocation.language, 'command.utils', 'lang_set', new_language)
		} else {
			app.i18n.get(invocation.language, 'command.utils', 'lang_change', new_language)
		})
		.set_color(app.configs.bot.embed_color)!

	invocation.edit_reply(discord.EditMessageParams{ content: '', embeds: [embed] })!
	return true
}
