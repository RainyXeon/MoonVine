module guild

import libs.discord.core as discord
import app.context
import app.database.quick
import app.utils

pub fn (mut h GuildEventHandler) on_interaction_create(interaction discord.InteractionCreateEvent) {
	// INFO: Preparing data with null handling
	if interaction.is_autocomplete() {
		interaction_autocomplete(mut h.app, interaction) or {
			h.app.log_error('Autocomplete error: ${err}')
			return
		}
		return
	}

	if !interaction.is_command() {
		return
	}

	guild_id := interaction.guild_id or { return }

	// INFO: Fast-path command lookup before touching DB/cache checks
	command_name := interaction.full_command_name('-') or { return }
	mut command := h.app.commands.data[command_name] or { return }

	if command.name.len == 0 {
		return
	}

	bot_id, bot_username, bot_avatar := if bot := h.app.client.users.me.get_cached() {
		bot.id, bot.username, bot.avatar or { '' }
	} else {
		'unknown', 'unknown', ''
	}

	mut user_id := 'unknown'
	mut username := 'unknown'
	if member := interaction.member {
		if user := member.user {
			user_id = user.id
			username = user.username
		}
	} else if user := interaction.user {
		user_id = user.id
		username = user.username
	}

	user_permission := if member := interaction.member {
		member.permissions
	} else {
		none
	}

	bot_language := quick.get_guild_language(mut h.app, guild_id)

	// INFO: Check blacklist
	is_guild_blacklisted := quick.check_guild_blacklist(mut h.app, guild_id) or {
		database_not_running(mut h.app)
		return
	}
	if is_guild_blacklisted {
		interaction.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'bl_guild', bot_id))
					.set_color(h.app.configs.bot.embed_color),
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	is_user_blacklisted := quick.check_user_blacklist(mut h.app, user_id) or {
		database_not_running(mut h.app)
		return
	}
	if is_user_blacklisted {
		interaction.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'bl_user', bot_id))
					.set_color(h.app.configs.bot.embed_color),
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	// INFO: Check ratelimit
	ratelimit := h.app.commands.ratelimit.acquire('${user_id}:${command_name}')
	if ratelimit.limited {
		ratelimit_reply(mut h.app, interaction, guild_id, ratelimit, bot_language)
		return
	}

	// INFO: Check availability
	if command.audio && h.app.lunalink.node_count() == 0 {
		interaction.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'bl_user', bot_id))
					.set_color(h.app.configs.bot.embed_color),
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}

	if command.same_voice_check {
		user_in_voice, user_same_voice := utils.check_user_voice(mut h.app.client, guild_id, user_id)
		if !(user_in_voice && user_same_voice) {
			interaction.reply(discord.CreateMessageParams{
				content: ' '
				embeds:  [
					discord.Embed{}
						.set_description(h.app.i18n.get(bot_language, 'error', if !user_in_voice {
							'no_in_voice'
						} else {
							'no_same_voice'
						}))
						.set_color(h.app.configs.bot.embed_color),
				]
			}) or {
				h.app.log_error('${err}')
				return
			}
			return
		}
	}

	if context.AccessableBy.manager in command.accessableby
		&& !discord.has_permission(user_permission, discord.PermissionFlagsBits.manage_guild, true) {
		interaction.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'user_no_perms', 'ManageGuild'))
					.set_color(h.app.configs.bot.embed_color),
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
	is_premium := is_admin || quick.check_user_premium(mut h.app, user_id)
	is_guild_premium := is_premium || quick.check_guild_premium(mut h.app, guild_id)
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
					.set_color(h.app.configs.bot.embed_color),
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
					.set_color(h.app.configs.bot.embed_color),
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
					.set_color(h.app.configs.bot.embed_color),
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
					.set_description(h.app.i18n.get(bot_language, 'error', 'no_guild_premium_desc'))
					.set_current_timestamp()
					.set_color(h.app.configs.bot.embed_color),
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

	h.app.log_info('[Discord I-SDK]: [Event]: Command [${command_name}] used by ${username} from ${guild_id}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		interaction.reply(discord.CreateMessageParams{
			content: ' '
			embeds:  [
				discord.Embed{}
					.set_description(h.app.i18n.get(bot_language, 'error', 'unexpeted_error', '${err}'))
					.set_color(h.app.configs.bot.embed_color),
			]
		}) or {
			h.app.log_error('${err}')
			return
		}
		return
	}
}

fn interaction_autocomplete(mut app context.App, interaction discord.InteractionCreateEvent) ! {
	guild_id := interaction.guild_id or { return }

	bot_language := quick.get_guild_language(mut app, guild_id)

	command_name := interaction.full_command_name('-') or { return }
	mut command := app.commands.data[command_name] or { return }

	if command.name.len == 0 {
		return
	}

	command.autocomplete(mut app, interaction, bot_language)!
}
