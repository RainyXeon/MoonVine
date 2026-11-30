module guild

import libs.discord
import context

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

	command_prefix := h.app.get_guild_prefix(guild_id)

	user_id := if h.app.client.users.me.cached != none {
		h.app.client.users.me.cached.id
	} else {
		''
	}

	parsed := parse_prefix_command(msg.content, user_id, command_prefix) or { return }

	resolved_name := h.app.commands.aliases[parsed.cmd] or { parsed.cmd }
	mut command := h.app.commands.data[resolved_name] or { return }

	if command.name.len == 0 {
		return
	}

	bot_language := h.app.get_guild_language(guild_id)
	mut invocation := context.CommandInvocation.from_message(h.app.client, msg, bot_language,
		command_prefix, parsed.args)

	h.app.log_info('[Command | Message] [${parsed.cmd}] used by ${msg.author.username} from ${guild_id}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}
