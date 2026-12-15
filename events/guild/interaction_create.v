module guild

import libs.discord
import context
import database.quick

pub fn (mut h GuildEventHandler) on_interaction_create(interaction discord.InteractionCreateEvent) {
	// INFO: Preparing data with null handling
	if !interaction.is_command() {
		return
	}

	if interaction.guild_id == none {
		return
	}

	bot_language := quick.get_guild_language(mut h.app, interaction.guild_id)

	bot_id, bot_username, bot_avatar := if bot := h.app.client.users.me.get_cached() {
		bot.id, bot.username, bot.avatar or { 'unknown' }
	} else {
		'unknown', 'unknown', 'unknown'
	}

	mut user_id := 'unknown'
	if member := interaction.member {
		if user := member.user {
			user_id = user.id
		}
	} else if user := interaction.user {
		user_id = user.id
	}

	mut username := 'unknown'
	if member := interaction.member {
		if user := member.user {
			username = user.username
		}
	} else if user := interaction.user {
		username = user.username
	}

	user_permission := if interaction.member != none {
		interaction.member.permissions
	} else {
		none
	}

	// INFO: Check blacklist
	is_guild_blacklisted := quick.check_guild_blacklist(mut h.app, interaction.guild_id) or {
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
		reply_embed(mut h.app, interaction, embed)
		return
	}

	is_user_blacklisted := quick.check_user_blacklist(mut h.app, user_id) or {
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
		reply_embed(mut h.app, interaction, embed)
		return
	}

	// INFO: Get command
	command_name := interaction.full_command_name('-') or { 'unknown' }
	defer {
		unsafe { command_name.free() }
	}
	mut command := h.app.commands.data[command_name] or { return }

	if command.name.len == 0 {
		return
	}

	// INFO: Check ratelimit
	rl_key := '${user_id}:${command_name}'
	ratelimit := h.app.commands.ratelimit.acquire(rl_key)
	unsafe { rl_key.free() }
	if ratelimit.limited {
		ratelimit_reply(mut h.app, interaction, interaction.guild_id, ratelimit, bot_language)
		return
	}

	// INFO: Check avalibility
	if command.same_voice_check {
		user_in_voice, user_same_voice := check_user_voice(mut h.app.client, interaction.guild_id, user_id)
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
			reply_embed(mut h.app, interaction, embed)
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
		reply_embed(mut h.app, interaction, embed)
		return
	}

	// INFO: Check accessibility
	is_owner := user_id == h.app.configs.bot.owner_id
	is_admin := is_owner || user_id in h.app.configs.bot.admin
	is_premium := is_admin || quick.check_user_premium(mut h.app, user_id)
	is_guild_premium := is_premium || quick.check_guild_premium(mut h.app, interaction.guild_id)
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
		reply_embed(mut h.app, interaction, embed)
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
		reply_embed(mut h.app, interaction, embed)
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
		reply_embed(mut h.app, interaction, embed)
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
		reply_embed(mut h.app, interaction, embed)
		return
	}

	// INFO: Execute command
	mut parsed := parse_interaction_options(interaction.data, interaction.subcommand_name())
	defer {
		unsafe { parsed.free() }
	}

	mut invocation := context.CommandInvocation.from_interaction(h.app, h.app.client, interaction,
		bot_language, '/', parsed.args, parsed.attachments) or {
		err_msg := '${err}'
		h.app.log_error(err_msg)
		unsafe { err_msg.free() }
		return
	}
	defer {
		unsafe { invocation.free() }
	}

	log_msg := '[Command | Interaction] [${command_name}] used by ${username} from ${interaction.guild_id}'
	h.app.log_info(log_msg)
	unsafe { log_msg.free() }

	command.execute(mut h.app, mut invocation) or {
		joined := command.name.join('-')
		fail_msg := 'Failed to execute command: ${joined}'
		err_msg := '${err}'
		h.app.log_error(fail_msg)
		h.app.log_error(err_msg)
		unsafe {
			joined.free()
			fail_msg.free()
			err_msg.free()
		}
		return
	}
}
