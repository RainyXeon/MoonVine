module premium

import context
import libs.discord
import database.models
import time
import utils

pub fn new_redeem_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['pm', 'redeem']
		description:       'Redeem your premium!'
		category:          'Premium'
		accessableby:      [context.AccessableBy.member]
		usage:             '<type> <code>'
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'type'
				description: 'Which type you want to redeem?'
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
				name:        'code'
				description: 'The code you want to redeem'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
			},
		]
	}
	command.execute = redeem_execute
	return command.name.join('-'), command
}

fn redeem_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	available_mode := ['guild', 'user']
	mode := invocation.args[0] or { '' }
	code := invocation.args[1] or { '' }

	bot_id, bot_avatar := if bot := app.client.users.me.get_cached() {
		bot.id, bot.avatar or { '' }
	} else {
		'unknown', ''
	}

	if mode.len == 0 || mode !in available_mode {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'redeem_invalid_mode'))
			.set_color(app.configs.bot.embed_color)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	if code.len == 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'redeem_invalid'))
			.set_color(app.configs.bot.embed_color)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	app.db.mutex.@lock()
	if mode == 'guild' {
		if _ := models.new_guild_premium_model(app.db.conn).get(guild_id) {
			app.db.mutex.unlock()
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'redeem_already_guild'))
				.set_color(app.configs.bot.embed_color)!
			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}
	} else {
		if _ := models.new_user_premium_model(app.db.conn).get(invocation.user.id) {
			app.db.mutex.unlock()
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.premium', 'redeem_already'))
				.set_color(app.configs.bot.embed_color)!
			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}
	}

	code_repo := models.new_code_model(app.db.conn)
	premium := code_repo.get(code) or {
		app.db.mutex.unlock()
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'redeem_invalid'))
			.set_color(app.configs.bot.embed_color)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	now_ms := time.now().unix_milli()
	if premium.expires_at > 0 && premium.expires_at < now_ms {
		app.db.mutex.unlock()
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'redeem_invalid'))
			.set_color(app.configs.bot.embed_color)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	code_repo.delete(code) or {
		app.db.mutex.unlock()
		return err
	}

	if mode == 'guild' {
		data := models.GuildPremium{
			guild_id:    guild_id
			redeemed_at: now_ms
			expires_at:  premium.expires_at
			plan:        premium.plan
		}
		models.new_guild_premium_model(app.db.conn).set(data) or {
			app.db.mutex.unlock()
			return err
		}
		app.db.mutex.unlock()
		app.cache.guild_premium.set(guild_id, data)

		embed := build_redeem_success_embed(app, invocation.language, bot_id, bot_avatar, premium)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		if app.configs.log_channel.premium_log.len != 0 {
			send_guild_redeem_log(mut app, mut invocation, data)!
		}
	} else {
		data := models.UserPremium{
			user_id:     invocation.user.id
			redeemed_at: now_ms
			expires_at:  premium.expires_at
			plan:        premium.plan
		}
		models.new_user_premium_model(app.db.conn).set(data) or {
			app.db.mutex.unlock()
			return err
		}
		app.db.mutex.unlock()
		app.cache.user_premium.set(invocation.user.id, data)

		embed := build_redeem_success_embed(app, invocation.language, bot_id, bot_avatar, premium)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		if app.configs.log_channel.premium_log.len != 0 {
			send_user_redeem_log(mut app, mut invocation, data)!
		}
	}

	return true
}

fn build_redeem_success_embed(app context.App, language string, bot_id string, bot_avatar string, premium models.Code) !discord.Embed {
	expiry_text := if premium.expires_at > i64(0) {
		'<t:${premium.expires_at / 1000}:F>'
	} else {
		'lifetime'
	}
	return discord.Embed{}
		.set_author(discord.EmbedAuthorParams{
			name:     app.i18n.get(language, 'command.premium', 'redeem_title')
			icon_url: discord.display_avatar_url(bot_id, bot_avatar)
		})
		.set_description(app.i18n.get(language, 'command.premium', 'redeem_desc', premium.plan, expiry_text))
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!
}

@[params]
struct GenerateEmbedParams {
	name             string
	id               string
	created_at       i64
	redeemed_at      i64
	expires_at       i64
	plan             string
	name_lang_string string = 'display_name'
	lang_title       string = 'guild_title'
}

fn generate_embed(mut app context.App, language string, params GenerateEmbedParams) !discord.Embed {
	expires_at := if params.expires_at < 0 {
		'lifetime'
	} else {
		'<t:${params.expires_at / 1000}:F>'
	}

	created_at := params.created_at / 1000
	redeemed_at := params.redeemed_at / 1000

	embed_field := [
		discord.EmbedField{
			name:  app.i18n.get(language, 'event.premium', params.name_lang_string)
			value: params.name
		},
		discord.EmbedField{
			name:  'ID'
			value: params.id
		},
		discord.EmbedField{
			name:  app.i18n.get(language, 'event.premium', 'createdAt')
			value: '<t:${created_at}:F>'
		},
		discord.EmbedField{
			name:  app.i18n.get(language, 'event.premium', 'redeemedAt')
			value: '<t:${redeemed_at}:F>'
		},
		discord.EmbedField{
			name:  app.i18n.get(language, 'event.premium', 'expiresAt')
			value: expires_at
		},
		discord.EmbedField{
			name:  app.i18n.get(language, 'event.premium', 'plan')
			value: params.plan
		},
	]

	return discord.Embed{}
		.set_author(name: app.i18n.get(language, 'event.premium', params.lang_title))
		.set_fields(embed_field)
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!
}

fn send_guild_redeem_log(mut app context.App, mut invocation context.CommandInvocation, premium models.GuildPremium) ! {
	channel := app.client.channels.fetch(app.configs.log_channel.premium_log) or {
		return err
	}
	guild := app.client.guilds.fetch(invocation.guild_id or { '' }) or { discord.Guild{} }

	if !channel.is_text_based() {
		return error('Channel ${app.configs.log_channel.premium_log} is not text based')
	}

	embed := generate_embed(mut app, invocation.language, GenerateEmbedParams{
		name:        if guild.name.len == 0 { 'unknown' } else { guild.name }
		id:          invocation.guild_id or { 'unknown' }
		created_at:  utils.snowflake_timestamp_ms(invocation.guild_id or { '' })
		expires_at:  premium.expires_at
		redeemed_at: premium.redeemed_at
		plan:        premium.plan
	})!

	channel.send(discord.CreateMessageParams{ content: ' ', embeds: [embed] })!
}

fn send_user_redeem_log(mut app context.App, mut invocation context.CommandInvocation, premium models.UserPremium) ! {
	channel := app.client.channels.fetch(app.configs.log_channel.premium_log) or {
		return err
	}

	if !channel.is_text_based() {
		return error('Channel ${app.configs.log_channel.premium_log} is not text based')
	}

	embed := generate_embed(mut app, invocation.language, GenerateEmbedParams{
		name:             invocation.user.username
		id:               invocation.user.id
		created_at:       utils.snowflake_timestamp_ms(invocation.user.id)
		expires_at:       premium.expires_at
		redeemed_at:      premium.redeemed_at
		plan:             premium.plan
		name_lang_string: 'username'
		lang_title:       'title'
	})!

	channel.send(discord.CreateMessageParams{ content: ' ', embeds: [embed] })!
}
