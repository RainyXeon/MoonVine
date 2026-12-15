module owner

import context
import libs.discord
import database.models

pub fn new_blacklist_command()  context.Command {
	mut command := context.Command{
		name:              ['blacklist']
		description:       'Blacklist specific users from using bot.'
		category:          'Owner'
		accessableby:      [context.AccessableBy.owner]
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'id'
				description: 'Action for this user or guild'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
			},
			discord.ApplicationCommandOption{
				name:        'action'
				description: 'Action for this user or guild'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
				choices:     [
					discord.ApplicationCommandOptionChoice{
						name:  'Add'
						value: 'add'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Remove'
						value: 'remove'
					},
				]
			},
			discord.ApplicationCommandOption{
				name:        'type'
				description: 'User or Guild'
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
		]
	}
	command.execute = blacklist_execute
	return command
}

fn blacklist_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	target_id := invocation.args[0] or { '' }
	target_mode := invocation.args[1] or { '' }
	target_type := invocation.args[2] or { '' }

	if target_mode != 'add' && target_mode != 'remove' {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'bl_invalid_mode'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	if target_type != 'user' && target_type != 'guild' {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'bl_invalid_type'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	if target_type == 'remove' {
		return remove_data(mut app, mut invocation, target_id, target_mode)
	} else {
		return add_data(mut app, mut invocation, target_id, target_mode)
	}
}

fn add_data(mut app context.App, mut invocation context.CommandInvocation, target_id string, target_mode string) !bool {
	if target_mode == 'user' {
		app.db.mutex.@lock()
		models.new_user_blacklist_model(app.db.conn).add(target_id)!
		app.db.mutex.unlock()
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'bl_add', target_id))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	} else {
		app.db.mutex.@lock()
		models.new_guild_blacklist_model(app.db.conn).add(target_id)!
		app.db.mutex.unlock()
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'bl_add', target_id))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}
}

fn remove_data(mut app context.App, mut invocation context.CommandInvocation, target_id string, target_mode string) !bool {
	if target_mode == 'user' {
		app.db.mutex.@lock()
		models.new_user_blacklist_model(app.db.conn).remove(target_id)!
		app.db.mutex.unlock()
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'bl_remove', target_id))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	} else {
		app.db.mutex.@lock()
		models.new_guild_blacklist_model(app.db.conn).remove(target_id)!
		app.db.mutex.unlock()
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.utils', 'bl_remove', target_id))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}
}
