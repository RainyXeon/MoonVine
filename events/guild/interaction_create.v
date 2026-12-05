module guild

import libs.discord
import context
import utils.database

pub fn (mut h GuildEventHandler) on_interaction_create(interaction discord.InteractionCreateEvent) {
	// INFO: Preparing data with null handling
	if !interaction.is_command() {
		return
	}

	bot_language := database.get_guild_language(mut h.app, interaction.guild_id or { '' })

	bot_id, bot_username, bot_avatar := if bot := h.app.client.users.me.cached {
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
	is_guild_blacklisted := database.check_guild_blacklist(mut h.app, interaction.guild_id or { '' }) or {
		database_not_running(mut h.app)
		return
	}
	if is_guild_blacklisted {
		interaction.reply(discord.CreateMessageParams{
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

	is_user_blacklisted := database.check_user_blacklist(mut h.app, user_id) or {
		database_not_running(mut h.app)
		return
	}
	if is_user_blacklisted {
		interaction.reply(discord.CreateMessageParams{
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

	// INFO: Get command
	command_name := interaction.full_command_name('-') or { 'unknown' }
	mut command := h.app.commands.data[command_name] or { return }

	if command.name.len == 0 {
		return
	}

	// INFO: Check avalibility
	if context.AccessableBy.manager in command.accessableby && discord.has_permission(user_permission, discord.PermissionFlagsBits.manage_guild, true) {
		interaction.reply(discord.CreateMessageParams{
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

	// INFO: Check accessibility
	is_owner := user_id == h.app.configs.bot.owner_id
	is_admin := is_owner || user_id in h.app.configs.bot.admin
	is_premium := is_admin || database.check_user_premium(mut h.app, user_id)
	is_guild_premium := is_premium || database.check_guild_premium(mut h.app, interaction.guild_id or { '' })
	is_both_user_and_guild :=
		(context.AccessableBy.guild_premium in command.accessableby)
			&& (context.AccessableBy.premium in command.accessableby)
	user_perm := [is_owner, is_admin, is_premium, is_guild_premium]

	if context.AccessableBy.owner in command.accessableby && !user_perm[0] {
		interaction.reply(discord.CreateMessageParams{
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
		interaction.reply(discord.CreateMessageParams{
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
		interaction.reply(discord.CreateMessageParams{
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
		interaction.reply(discord.CreateMessageParams{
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
	parsed := parse_interaction_options(interaction.data, interaction.subcommand_name())

	mut invocation := context.CommandInvocation.from_interaction(h.app, h.app.client, interaction,
		bot_language, '/', parsed.args, parsed.attachments) or {
		h.app.log_error('${err}')
		return
	}

	h.app.log_info('[Command | Interaction] [${command_name}] used by ${username} from ${interaction.guild_id or { 'unknown' }}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}
