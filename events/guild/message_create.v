module guild

import libs.discord
import context
import models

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
	if msg.author.bot or { false } { return }
	if !h.app.configs.message_content.commands.enable { return }

	channel := h.app.client.channels.fetch(msg.channel_id) or {
		h.app.log_error('${err}')
		return
	}

	if channel.channel_type == 1 { return }


	mut bot_language := h.app.configs.bot.language

	guild_language := models.Language{}.get(h.app.db.conn, msg.guild_id or { '' }) or {
		models.Language{}
	}

	if guild_language.language.len != 0 {
		bot_language = guild_language.language
	} else {
		models.Language{}.set(h.app.db.conn, msg.guild_id or { '' }, bot_language) or {
			h.app.log_error('${err}')
			return
		}
	}

	mut command_prefix := h.app.configs.message_content.commands.prefix

	guild_prefix := models.Prefix{}.get(h.app.db.conn, msg.guild_id or { '' }) or {
		models.Prefix{}
	}

	if guild_prefix.prefix.len != 0 {
		command_prefix = guild_prefix.prefix
	} else {
		models.Prefix{}.set(h.app.db.conn, msg.guild_id or { '' }, command_prefix) or {
			h.app.log_error('${err}')
			return
		}
	}

	user_id := if h.app.client.users.me.cached != none {
		h.app.client.users.me.cached.id
	} else {
		''
	}

	parsed := parse_prefix_command(msg.content, user_id, command_prefix) or { return }

	if parsed.cmd !in h.app.commands.data && parsed.cmd !in h.app.commands.aliases {
		return
	}

	mut command := if parsed.cmd in h.app.commands.aliases {
		h.app.commands.data[h.app.commands.aliases[parsed.cmd]]
	} else {
		h.app.commands.data[parsed.cmd]
	}

	if command.name.len == 0 { return }

	mut invocation := context.CommandInvocation.from_message(h.app.client, msg, bot_language, command_prefix, parsed.args)

	h.app.log_info('[Command | Message] [${parsed.cmd}] used by ${msg.author.username} from ${msg.guild_id or { 'unknown' }}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}
