module guild

import libs.discord
import context
import database.quick

pub fn (mut h GuildEventHandler) on_message_create(msg discord.Message) {
	// INFO: Preparing data with null handling
	if msg.author.bot or { false } {
		return
	}
	if !h.app.configs.message_content.commands.enable {
		return
	}
	if msg.content.len == 0 {
		return
	}

	guild_id := msg.guild_id or { return }

	bot_id, bot_username, bot_avatar := if bot := h.app.client.users.me.get_cached() {
		bot.id, bot.username, bot.avatar or { 'unknown' }
	} else {
		'unknown', 'unknown', 'unknown'
	}

	bot_language := quick.get_guild_language(mut h.app, guild_id)

	user_permission := if user_member := h.app.client.guilds.fetch_member(guild_id, msg.author.id) {
		user_member.permissions
	} else {
		none
	}

	command_prefix := quick.get_guild_prefix(mut h.app, guild_id)

	// INFO: Check blacklist
	is_guild_blacklisted := quick.check_guild_blacklist(mut h.app, guild_id) or {
		database_not_running(mut h.app)
		return
	}
	if is_guild_blacklisted {
		embed := discord.Embed{}
			.set_description(h.app.i18n.get(bot_language, 'error', 'bl_guild', bot_id))
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	is_user_blacklisted := quick.check_user_blacklist(mut h.app, msg.author.id) or {
		database_not_running(mut h.app)
		return
	}
	if is_user_blacklisted {
		embed := discord.Embed{}
			.set_description(h.app.i18n.get(bot_language, 'error', 'bl_user', bot_id))
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	// INFO: Get command
	mut parsed := parse_prefix_command(msg.content, bot_id, command_prefix) or { return }
	defer {
		unsafe { parsed.free() }
	}

	resolved_name := h.app.commands.aliases[parsed.cmd] or { parsed.cmd }
	mut command := h.app.commands.data[resolved_name] or { return }

	if command.name.len == 0 {
		return
	}

	// INFO: Check ratelimit
	cmd_joined := command.name.join('-')
	defer {
		unsafe { cmd_joined.free() }
	}
	rl_key := '${msg.author.id}:${cmd_joined}'
	ratelimit := h.app.commands.ratelimit.acquire(rl_key)
	unsafe { rl_key.free() }
	if ratelimit.limited {
		ratelimit_reply(mut h.app, msg, guild_id, ratelimit, bot_language)
		return
	}

	// INFO: Check avalibility
	if command.same_voice_check {
		user_in_voice, user_same_voice := check_user_voice(mut h.app.client, guild_id, msg.author.id)
		if !(user_in_voice && user_same_voice) {
			embed := discord.Embed{}
				.set_description(h.app.i18n.get(bot_language, 'error', if !user_in_voice {
					'no_in_voice'
				} else {
					'no_same_voice'
				}))
				.set_color(h.app.configs.bot.embed_color) or {
				err_msg := '${err}'
				h.app.log_error(err_msg)
				unsafe { err_msg.free() }
				return
			}
			reply_embed(mut h.app, msg, embed)
			return
		}
	}

	if context.AccessableBy.manager in command.accessableby && discord.has_permission(user_permission, discord.PermissionFlagsBits.manage_guild, true) {
		embed := discord.Embed{}
			.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'ManageGuild'))
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	// INFO: Check accessibility
	is_owner := msg.author.id == h.app.configs.bot.owner_id
	is_admin := is_owner || msg.author.id in h.app.configs.bot.admin
	is_premium := is_admin || quick.check_user_premium(mut h.app, msg.author.id)
	is_guild_premium := is_premium || quick.check_guild_premium(mut h.app, guild_id)
	is_both_user_and_guild :=
		(context.AccessableBy.guild_premium in command.accessableby)
			&& (context.AccessableBy.premium in command.accessableby)

	if context.AccessableBy.owner in command.accessableby && !is_owner {
		embed := discord.Embed{}
			.set_description(h.app.i18n.get(bot_language, 'error', 'owner_only'))
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	if context.AccessableBy.admin in command.accessableby && !is_admin {
		embed := discord.Embed{}
			.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'dreamvast@admin'))
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	if !is_both_user_and_guild && context.AccessableBy.premium in command.accessableby && !is_premium {
		avatar_url := discord.display_avatar_url(bot_id, bot_avatar)
		defer {
			unsafe { avatar_url.free() }
		}
		embed := discord.Embed{}
			.set_author(discord.EmbedAuthorParams{
				name:     bot_username
				icon_url: avatar_url
			})
			.set_description(h.app.i18n.get(bot_language, 'error', 'no_premium_desc'))
			.set_current_timestamp()
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	if !is_both_user_and_guild && context.AccessableBy.guild_premium in command.accessableby && !is_guild_premium {
		avatar_url := discord.display_avatar_url(bot_id, bot_avatar)
		defer {
			unsafe { avatar_url.free() }
		}
		embed := discord.Embed{}
			.set_author(discord.EmbedAuthorParams{
				name:     bot_username
				icon_url: avatar_url
			})
			.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'no_guild_premium_desc'))
			.set_current_timestamp()
			.set_color(h.app.configs.bot.embed_color) or {
			err_msg := '${err}'
			h.app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		}
		reply_embed(mut h.app, msg, embed)
		return
	}

	// INFO: Execute command
	mut invocation := context.CommandInvocation.from_message(h.app, h.app.client, msg, bot_language,
		command_prefix, parsed.args)
	defer {
		unsafe { invocation.free() }
	}

	log_msg := '[Command | Message] [${parsed.cmd}] used by ${msg.author.username} from ${guild_id}'
	h.app.log_info(log_msg)
	unsafe { log_msg.free() }

	command.execute(mut h.app, mut invocation) or {
		fail_msg := 'Failed to execute command: ${cmd_joined}'
		err_msg := '${err}'
		h.app.log_error(fail_msg)
		h.app.log_error(err_msg)
		unsafe {
			fail_msg.free()
			err_msg.free()
		}
		return
	}
}
