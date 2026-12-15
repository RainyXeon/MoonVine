module premium

import context
import libs.discord
import database.quick

pub fn new_profile_command()  context.Command {
	mut command := context.Command{
		name:              ['pm', 'profile']
		description:       'View premium profile from user or guild!'
		category:          'Premium'
		accessableby:      [context.AccessableBy.member]
		usage:             '<type> <id>'
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'type'
				description: 'Which type you want to view?'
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
				name:        'user'
				description: 'ID you want to view (ONLY IN USER TYPE)'
				option_type: int(discord.ApplicationCommandOptionType.user)
				required:    false
			},
		]
	}
	command.execute = profile_execute
	return command
}

fn profile_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	mode := invocation.args[0] or { '' }
	id := invocation.args[1] or { '' }

	bot_id, bot_avatar := if bot := app.client.users.me.get_cached() {
		bot.id, bot.avatar or { '' }
	} else {
		'unknown', ''
	}

	match mode {
		'guild' { return guild_view_profile(mut app, mut invocation, bot_id, bot_avatar) }
		'user' { return user_view_profile(mut app, mut invocation, bot_id, bot_avatar, id) }
		else {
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
	}
}

fn guild_view_profile(mut app context.App, mut invocation context.CommandInvocation, bot_id string, bot_avatar string) !bool {
	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	guild := app.client.guilds.fetch(guild_id)!
	avatar_url := discord.display_avatar_url(bot_id, bot_avatar, size: 2048)
	defer {
		unsafe { avatar_url.free() }
	}

	app.db.mutex.lock()
	premium_plan := quick.get_guild_premium(mut app, guild_id) or {
		app.db.mutex.@unlock()
		embed := discord.Embed{}
			.set_author(discord.EmbedAuthorParams{
				url:  avatar_url
				name: app.i18n.get(invocation.language, 'error', 'no_premium_author')
			})
			.set_description(app.i18n.get(invocation.language, 'error', 'no_guild_premium_desc'))
			.set_current_timestamp()
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}
	app.db.mutex.@unlock()

	expires_str := if premium_plan.expires_at < 0 {
		'lifetime'
	} else {
		'<t:${premium_plan.expires_at / 1000}:F>'
	}
	defer {
		unsafe { expires_str.free() }
	}

	embed := discord.Embed{}
		.set_author(discord.EmbedAuthorParams{
			url:  avatar_url
			name: app.i18n.get(invocation.language, 'command.premium', 'guild_profile_author')
		})
		.set_description(app.i18n.get(invocation.language, 'command.premium', 'guild_profile_desc', guild.name, premium_plan.plan, expires_str))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!
	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}

fn user_view_profile(mut app context.App, mut invocation context.CommandInvocation, bot_id string, bot_avatar string, id string) !bool {
	mut user := invocation.user
	if id.len > 0 {
		pre_user := invocation.parse_mention(id)!
		if pre_user is discord.User {
			user = pre_user
		}
	}

	if user.id == app.configs.bot.owner_id {
		return user_view_profile_reply(mut app, mut invocation, bot_id, bot_avatar, user.username, 'bot@owner', 'lifetime')
	}

	if user.id in app.configs.bot.admin {
		return user_view_profile_reply(mut app, mut invocation, bot_id, bot_avatar, user.username, 'bot@admin', 'lifetime')
	}

	app.db.mutex.lock()
	premium_plan := quick.get_user_premium(mut app, user.id) or {
		app.db.mutex.@unlock()
		avatar_url := discord.display_avatar_url(bot_id, bot_avatar, size: 2048)
		embed := discord.Embed{}
			.set_author(discord.EmbedAuthorParams{
				url:  avatar_url
				name: app.i18n.get(invocation.language, 'command.premium', 'profile_author')
			})
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'profile_error_desc', user.username))
			.set_current_timestamp()
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe {
				avatar_url.free()
				(&array(&embeds)).free()
			}
		}
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}
	app.db.mutex.@unlock()

	expires_str := if premium_plan.expires_at < 0 {
		'lifetime'
	} else {
		'<t:${premium_plan.expires_at / 1000}:F>'
	}
	defer {
		unsafe { expires_str.free() }
	}
	return user_view_profile_reply(mut app, mut invocation, bot_id, bot_avatar, user.username, premium_plan.plan, expires_str)
}

fn user_view_profile_reply(mut app context.App, mut invocation context.CommandInvocation, bot_id string, bot_avatar string, username string, plan string, expires_at string) !bool {
	avatar_url := discord.display_avatar_url(bot_id, bot_avatar, size: 2048)
	embed := discord.Embed{}
		.set_author(discord.EmbedAuthorParams{
			url:  avatar_url
			name: app.i18n.get(invocation.language, 'command.premium', 'profile_author')
		})
		.set_description(app.i18n.get(invocation.language, 'command.premium', 'profile_desc', username, plan, expires_at))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!
	mut embeds := [embed]
	defer {
		unsafe {
			avatar_url.free()
			(&array(&embeds)).free()
		}
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}