module premium

import src.context
import libs.discord.core as discord
import src.database.models
import math
import src.utils
import time

pub fn new_list_command() context.Command {
	mut command := context.Command{
		name:              ['pm', 'list']
		description:       'List premium from user or guild!'
		category:          'Premium'
		accessableby:      [context.AccessableBy.admin]
		usage:             '<type> <page>'
		aliases:           ['prl']
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'type'
				description: 'Which type you want to list?'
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
				name:        'page'
				description: 'Page you want to view'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    false
			},
		]
	}
	command.execute = list_execute
	return command
}

fn list_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	available_mode := ['guild', 'user']
	mode := invocation.args[0] or { '' }
	page := invocation.args[1] or { '' }

	match mode {
		'guild' {
			return list_guild_mode(mut app, mut invocation, if page.len > 0 {
				page.i64()
			} else {
				i64(-1)
			})!
		}
		'user' {
			return list_user_mode(mut app, mut invocation, if page.len > 0 {
				page.i64()
			} else {
				i64(-1)
			})!
		}
		else {
			if mode.len == 0 || mode !in available_mode {
				embed := discord.Embed{}
					.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', '**guild** / **user**'))
					.set_color(app.configs.bot.embed_color)!
				invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
				return true
			}
		}
	}

	return true
}

fn list_guild_mode(mut app context.App, mut invocation context.CommandInvocation, page i64) !bool {
	all_guilds := models.new_guild_premium_model(app.db.conn).all()!

	mut pages_num := math.ceil(all_guilds.len / 10)
	if pages_num == 0 { pages_num = 1 }

	mut guilds_strings := []string{}

	for i, guild in all_guilds {
		guilds_strings << '`${i + 1}. ${guild.guild_id} - ${guild.plan}`'
	}

	mut pages := []discord.Embed{}

	for i := 0; i < pages_num; i++ {
		str := guilds_strings[(i * 10)..math.min((i * 10) + 10, guilds_strings.len)].join('\n')

		embed := discord.Embed{}
			.set_author(
				name: app.i18n.get(invocation.language, 'command.premium', 'guild_list_title')
			)
			.set_description(if str.len == 0 { '  Nothing' } else { str })
			.set_footer(text: '${i + 1}/${pages_num}')
			.set_color(app.configs.bot.embed_color)!

		pages << embed
	}

	if page == i64(-1) {
		if all_guilds.len > 10 {
			utils.create_page(mut app, mut invocation, pages, 1 * time.minute, invocation.language)!
			return true
		} else {
			invocation.edit_reply(discord.EditMessageParams{ embeds: [pages[0]] })!
			return true
		}
	} else {
		if page == 0 {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'guild_list_notnumber'))
				.set_color(app.configs.bot.embed_color)!
			invocation.edit_reply(discord.EditMessageParams{ embeds: [embed] })!
			return true
		}

		if page > pages_num || page < 1 {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'guild_list_page_notfound', pages_num.str()))
				.set_color(app.configs.bot.embed_color)!
			invocation.edit_reply(discord.EditMessageParams{ embeds: [embed] })!
			return true
		}

		page_num := page - 1
		invocation.edit_reply(discord.EditMessageParams{ embeds: [pages[page_num]] })!
		return true
	}
}

fn list_user_mode(mut app context.App, mut invocation context.CommandInvocation, page i64) !bool {
	all_users := models.new_user_premium_model(app.db.conn).all()!

	mut pages_num := math.ceil(all_users.len / 10)
	if pages_num == 0 { pages_num = 1 }

	mut users_strings := []string{}

	for i, user in all_users {
		users_strings << '`${i + 1}. ${user.user_id} - ${user.plan}`'
	}

	mut pages := []discord.Embed{}

	for i := 0; i < pages_num; i++ {
		str := users_strings[(i * 10)..math.min((i * 10) + 10, users_strings.len)].join('\n')

		embed := discord.Embed{}
			.set_author(name: app.i18n.get(invocation.language, 'command.premium', 'list_title'))
			.set_description(if str.len == 0 { '  Nothing' } else { str })
			.set_footer(text: '${i + 1}/${pages_num}')
			.set_color(app.configs.bot.embed_color)!

		pages << embed
	}

	if page == i64(-1) {
		if all_users.len > 10 {
			utils.create_page(mut app, mut invocation, pages, 1 * time.minute, invocation.language)!
			return true
		} else {
			invocation.edit_reply(discord.EditMessageParams{ embeds: [pages[0]] })!
			return true
		}
	} else {
		if page == 0 {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'list_notnumber'))
				.set_color(app.configs.bot.embed_color)!
			invocation.edit_reply(discord.EditMessageParams{ embeds: [embed] })!
			return true
		}

		if page > pages_num || page < 1 {
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'list_page_notfound', pages_num.str()))
				.set_color(app.configs.bot.embed_color)!
			invocation.edit_reply(discord.EditMessageParams{ embeds: [embed] })!
			return true
		}

		page_num := page - 1
		invocation.edit_reply(discord.EditMessageParams{ embeds: [pages[page_num]] })!
		return true
	}
}
