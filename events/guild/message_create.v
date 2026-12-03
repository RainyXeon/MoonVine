module guild

import libs.discord
import context
import database.models

struct ParsedCommand {
	cmd  string
	args []string
}

fn parse_prefix_command(content string, bot_id string, pfx string) ?ParsedCommand {
	mention_plain := '<@${bot_id}>'
	mention_nick := '<@!${bot_id}>'

	mut rest := ''
	if content.starts_with(mention_plain) {
		rest = content[mention_plain.len..]
	} else if content.starts_with(mention_nick) {
		rest = content[mention_nick.len..]
	} else if content.len >= pfx.len && content[..pfx.len].to_lower() == pfx.to_lower() {
		rest = content[pfx.len..]
	} else {
		return none
	}

	mut parts := rest.trim_space().fields()
	if parts.len == 0 {
		return none
	}

	cmd := parts[0].to_lower()
	args := if parts.len > 1 { parts[1..] } else { []string{} }
	return ParsedCommand{
		cmd:  cmd
		args: args
	}
}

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
	bot_avatar := if h.app.client.users.me.cached != none {
		h.app.client.users.me.cached.avatar or { '' }
	} else {
		'unknown'
	}

	bot_id := if h.app.client.users.me.cached != none {
		h.app.client.users.me.cached.id
	} else {
		'unknown'
	}

	bot_username := if h.app.client.users.me.cached != none {
		h.app.client.users.me.cached.username
	} else {
		'unknown'
	}

	bot_user_id := if h.app.client.users.me.cached != none {
		h.app.client.users.me.cached.id
	} else {
		''
	}

	user_permission := if user_member := h.app.client.guilds.fetch_member(guild_id, msg.author.id) {
		user_member.permissions
	} else {
		none
	}

	bot_language := get_guild_language(mut h.app, guild_id)

	command_prefix := get_guild_prefix(mut h.app, guild_id)

	// INFO: Get command
	parsed := parse_prefix_command(msg.content, bot_user_id, command_prefix) or { return }

	resolved_name := h.app.commands.aliases[parsed.cmd] or { parsed.cmd }
	mut command := h.app.commands.data[resolved_name] or { return }

	if command.name.len == 0 {
		return
	}

	// INFO: Check avalibility
  if context.AccessableBy.manager in command.accessableby && discord.has_permission(user_permission, discord.PermissionFlagsBits.manage_guild, true) {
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

	// INFO: Check accessibility
	is_owner := msg.author.id == h.app.configs.bot.owner_id
	is_admin := is_owner || msg.author.id in h.app.configs.bot.admin
	is_premium := is_admin || check_premium(mut h.app, msg.author.id)
	is_guild_premium := is_premium || check_guild_premium(mut h.app, guild_id)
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

	h.app.log_info('[Command | Message] [${parsed.cmd}] used by ${msg.author.username} from ${guild_id}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}

fn get_guild_prefix(mut app context.App, guild_id string) string {
	if guild_id.len == 0 {
		return app.configs.message_content.commands.prefix
	}

	if cached := app.cache.prefix.get(guild_id) {
		return cached
	}

	mut resolved := app.configs.message_content.commands.prefix
	row := models.new_prefix_model(app.db.conn).get(guild_id) or { models.Prefix{} }
	if row.prefix.len != 0 {
		resolved = row.prefix
	}

	app.cache.prefix.set(guild_id, resolved)
	return resolved
}

fn check_premium(mut app context.App, user_id string) bool {
	if app.cache.guild_premium.get(user_id) != none {
		return true
	}

	row := models.new_premium_model(app.db.conn).get(user_id) or { models.Premium{} }
	if row.user_id.len != 0 {
		return true
	}

	return false
}

fn check_guild_premium(mut app context.App, guild_id string) bool {
	if app.cache.guild_premium.get(guild_id) != none {
		return true
	}

	row := models.new_guild_premium_model(app.db.conn).get(guild_id) or { models.GuildPremium{} }
	if row.guild_id.len != 0 {
		return true
	}

	return false
}
