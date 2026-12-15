module premium

import context
import libs.discord
import database.models

pub fn new_remove_command()  context.Command {
	mut command := context.Command{
		name:              ['pm', 'remove']
		description:       'Remove premium from user or guild!'
		category:          'Premium'
		accessableby:      [context.AccessableBy.admin]
		usage:             '<type> <id>'
		aliases:           ['prm']
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'type'
				description: 'Which type you want to remove?'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
				choices:     [
					discord.ApplicationCommandOptionChoice{
						name:  'User'
						value: 'user'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Guild'
						value: 'guild'
					},
				]
			},
			discord.ApplicationCommandOption{
				name:        'id'
				description: 'ID you want to remove'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
			},
		]
	}
	command.execute = remove_execute
	return command
}

fn remove_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	mode := invocation.args[0] or { '' }
	id := invocation.args[1] or { '' }

	if mode != 'guild' && mode != 'user' {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', '**guild** / **user**'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	if id.len == 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', if mode == 'guild' {
				'guild_remove_no_params'
			} else {
				'remove_no_params'
			}))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	app.db.mutex.@lock()
	if mode == 'guild' {
		guild_repo := models.new_guild_premium_model(app.db.conn)
		mut existing := guild_repo.get(id) or {
			app.db.mutex.unlock()
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'guild_remove_404', id))
				.set_color(app.configs.bot.embed_color)!
			mut embeds := [embed]
			defer {
				unsafe { (&array(&embeds)).free() }
			}
			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
			return true
		}
		unsafe { existing.free() }

		guild_repo.delete(id) or {
			app.db.mutex.unlock()
			return err
		}
		app.db.mutex.unlock()
		app.cache.guild_premium.delete(id)

		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'guild_remove_desc', id))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	} else {
		user_repo := models.new_user_premium_model(app.db.conn)
		mut existing := user_repo.get(id) or {
			app.db.mutex.unlock()
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'remove_404', id))
				.set_color(app.configs.bot.embed_color)!
			mut embeds := [embed]
			defer {
				unsafe { (&array(&embeds)).free() }
			}
			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
			return true
		}
		unsafe { existing.free() }

		user_repo.delete(id) or {
			app.db.mutex.unlock()
			return err
		}
		app.db.mutex.unlock()
		app.cache.user_premium.delete(id)

		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'remove_desc', id))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}
}
