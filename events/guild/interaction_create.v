module guild

import libs.discord
import context
import models

pub fn convert_option(opt_type int, value string) ?string {
	return match opt_type {
		int(discord.ApplicationCommandOptionType.user) { '<@${value}>' }
		int(discord.ApplicationCommandOptionType.role) { '<@&${value}>' }
		int(discord.ApplicationCommandOptionType.channel) { '<#${value}>' }
		else { none }
	}
}

pub struct ParsedOptions {
pub mut:
	args        []string
	attachments []discord.Attachment
}

pub fn parse_interaction_options(
	interaction_data ?discord.InteractionData,
	subcommand_name ?string
) ParsedOptions {
	mut parser := ParsedOptions{}
	data := interaction_data or { return parser }
	options := data.options or { return parser }

	parser.walk(options, subcommand_name, data.resolved)
	return parser
}

fn (mut p ParsedOptions) walk(
	data_array []discord.InteractionDataOption,
	subcommand_name ?string,
	resolved ?discord.ResolvedData
) {
	for data in data_array {
		match data.option_type {
			int(discord.ApplicationCommandOptionType.sub_command) {
				p.walk(data.options or { [] }, subcommand_name, resolved)
				continue
			}
			int(discord.ApplicationCommandOptionType.sub_command_group) {
				if sub_name := subcommand_name {
					for sub in data.options or { [] } {
						if sub.name == sub_name {
							p.walk(sub.options or { [] }, subcommand_name, resolved)
							break
						}
					}
				}
				continue
			}
			int(discord.ApplicationCommandOptionType.attachment) {
				if val := data.value {
					if res := resolved {
						if att_map := res.attachments {
							if att := att_map[val.str()] {
								p.attachments << att
							}
						}
					}
				}
				continue
			}
			else {}
		}

		if val := data.value {
			val_str := val.str()
			if formatted := convert_option(data.option_type, val_str) {
				p.args << formatted
			} else {
				p.args << val_str
			}
		}

		for opt in data.options {
			if opt_val := opt.value {
				p.args << opt_val.str()
			}
		}
	}
}

fn arg_convert(data_array []discord.InteractionDataOption) {
	for data in data_array {
		if data.option_type == int(discord.ApplicationCommandOptionType.sub_command) {
			if data.options != none {
				arg_convert(data.options)
			} else {
				return
			}
		}
	}
}

pub fn (mut h GuildEventHandler) on_interaction_create(interaction discord.InteractionCreateEvent) {
	if !interaction.is_command() { return }

	mut bot_language := h.app.configs.bot.language

	guild_language := models.Language{}.get(h.app.db.conn, interaction.guild_id or { '' }) or {
		models.Language{}
	}

	if guild_language.language.len != 0 {
		bot_language = guild_language.language
	} else {
		models.Language{}.set(h.app.db.conn, interaction.guild_id or { '' }, bot_language) or {
			h.app.log_error('${err}')
			return
		}
	}

	command_name := (interaction.full_command_name('-') or { 'unknown' })

	if command_name !in h.app.commands.data {
		return
	}

	mut command := h.app.commands.data[command_name]

	if command.name.len == 0 { return }

	parsed := parse_interaction_options(interaction.data,
		interaction.subcommand_name())

	mut invocation := context.CommandInvocation.from_interaction(h.app.client, interaction, bot_language, '/', parsed.args, parsed.attachments) or {
		h.app.log_error('${err}')
		return
	}

	username := if interaction.member != none {
		if interaction.member.user != none {
			interaction.member.user.username
		} else {
			'unknown'
		}
	} else {
		'unknown'
	}

	h.app.log_info('[Command | Interaction] [${command_name}] used by ${username} from ${interaction.guild_id or { 'unknown' }}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}
