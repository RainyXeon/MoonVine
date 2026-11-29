module guild

import libs.discord
import context

pub fn (mut h GuildEventHandler) on_interaction_create(interaction discord.InteractionCreateEvent) {
	if !interaction.is_command() { return }

	command_name := (interaction.full_command_name('-') or { 'unknown' })

	if command_name !in h.app.commands {
		return
	}

	mut command := h.app.commands[command_name]

	mut invocation := context.CommandInvocation.from_interaction(
		h.app.client, interaction, h.app.configs.bot.language, command_prefix, [],
	) or {
		h.app.log_error(err.str())
		return
	}

	username := if interaction.member != none {
		if interaction.member.user != none {
			interaction.member.user.username
		} else {
			"unknown"
		}
	} else {
		"unknown"
	}

	h.app.log_info("[Command | Interaction] [${command_name}] used by ${username} from ${interaction.guild_id or { "unknown" }}")

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error(err.str())
		return
	}
}
