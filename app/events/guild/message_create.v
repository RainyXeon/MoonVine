module guild

import libs.discord.core as discord
import app.context
import app.database.quick
import app.utils

pub fn (mut h GuildEventHandler) on_message_create(msg discord.Message) {
	// INFO: Preparing data with null handling
	if (msg.author.bot or { false }) && msg.author.id != '977148321682575410' {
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
		bot.id, bot.username, bot.avatar or { '' }
	} else {
		'unknown', 'unknown', ''
	}

	// INFO: Fast-path prefix check before touching blacklist/language/member lookups
	command_prefix := quick.get_guild_prefix(mut h.app, guild_id)
	parsed := parse_prefix_command(msg.content, bot_id, command_prefix) or { return }

	resolved_name := h.app.commands.aliases[parsed.cmd] or { parsed.cmd }
	mut command := h.app.commands.data[resolved_name] or { return }

	if command.name.len == 0 {
		return
	}

	bot_language := quick.get_guild_language(mut h.app, guild_id)

	// INFO: Check blacklist
	is_guild_blacklisted := quick.check_guild_blacklist(mut h.app, guild_id) or {
		database_not_running(mut h.app)
		return
	}
	if is_guild_blacklisted {
		msg.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'bl_guild', bot_id))
					.set_color(h.app.configs.bot.embed_color) or {
					h.app.log_error('${err}')
					return
				},
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	is_user_blacklisted := quick.check_user_blacklist(mut h.app, msg.author.id) or {
		database_not_running(mut h.app)
		return
	}
	if is_user_blacklisted {
		msg.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'bl_user', bot_id))
					.set_color(h.app.configs.bot.embed_color) or {
					h.app.log_error('${err}')
					return
				},
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	// INFO: Check ratelimit
	ratelimit := h.app.commands.ratelimit.acquire('${msg.author.id}:${command.name.join('-')}')
	if ratelimit.limited {
		ratelimit_reply(mut h.app, msg, guild_id, ratelimit, bot_language)
		return
	}

	// INFO: Check availability
	if command.same_voice_check {
		user_in_voice, user_same_voice := utils.check_user_voice(mut h.app.client, guild_id, msg.author.id)
		if !(user_in_voice && user_same_voice) {
			msg.reply(discord.CreateMessageParams{
				content: ' '
				embeds:  [
					discord.Embed{}
						.set_description(h.app.i18n.get(bot_language, 'error', if !user_in_voice {
							'no_in_voice'
						} else {
							'no_same_voice'
						}))
						.set_color(h.app.configs.bot.embed_color) or {
						h.app.log_error('${err}')
						return
					},
				]
			}) or {
				h.app.log_error('${err}')
				return
			}
			return
		}
	}

	if context.AccessableBy.manager in command.accessableby {
		user_permission := if user_member := h.app.client.guilds.fetch_member(guild_id, msg.author.id) {
			user_member.permissions
		} else {
			none
		}
		if !discord.has_permission(user_permission, discord.PermissionFlagsBits.manage_guild, true) {
			msg.reply(discord.CreateMessageParams{
				content: ' '
				embeds:  [
					discord.Embed{}
						.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'ManageGuild'))
						.set_color(h.app.configs.bot.embed_color) or {
						h.app.log_error('${err}')
						return
					},
				]
			}) or {
				h.app.log_error('${err}')
				return
			}
			return
		}
	}

	// INFO: Check accessibility
	is_owner := msg.author.id == h.app.configs.bot.owner_id
	is_admin := is_owner || msg.author.id in h.app.configs.bot.admin
	is_premium := is_admin || quick.check_user_premium(mut h.app, msg.author.id)
	is_guild_premium := is_premium || quick.check_guild_premium(mut h.app, guild_id)
	is_both_user_and_guild :=
		(context.AccessableBy.guild_premium in command.accessableby)
			&& (context.AccessableBy.premium in command.accessableby)
	user_perm := [is_owner, is_admin, is_premium, is_guild_premium]

	if context.AccessableBy.owner in command.accessableby && !user_perm[0] {
		msg.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'owner_only'))
					.set_color(h.app.configs.bot.embed_color) or {
					h.app.log_error('${err}')
					return
				},
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	if context.AccessableBy.admin in command.accessableby && !user_perm[1] {
		msg.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'dreamvast@admin'))
					.set_color(h.app.configs.bot.embed_color) or {
					h.app.log_error('${err}')
					return
				},
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	if !is_both_user_and_guild && context.AccessableBy.premium in command.accessableby && !user_perm[2] {
		msg.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_author(discord.EmbedAuthorParams{
						name:     bot_username
						icon_url: discord.display_avatar_url(bot_id, bot_avatar)
					})
					.set_description(h.app.i18n.get(bot_language, 'error', 'no_premium_desc'))
					.set_current_timestamp()
					.set_color(h.app.configs.bot.embed_color) or {
					h.app.log_error('${err}')
					return
				},
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	if !is_both_user_and_guild && context.AccessableBy.guild_premium in command.accessableby && !user_perm[3] {
		msg.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_author(discord.EmbedAuthorParams{
						name:     bot_username
						icon_url: discord.display_avatar_url(bot_id, bot_avatar)
					})
					.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'no_guild_premium_desc'))
					.set_current_timestamp()
					.set_color(h.app.configs.bot.embed_color) or {
					h.app.log_error('${err}')
					return
				},
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	// INFO: Execute command
	mut invocation := context.CommandInvocation.from_message(h.app, h.app.client, msg, bot_language,
		command_prefix, parsed.args)

	h.app.log_info('[Discord I-SDK]: [Event]: Command [${parsed.cmd}] used by ${msg.author.username} from ${guild_id}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}
