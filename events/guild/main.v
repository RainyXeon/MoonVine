module guild

import context
import libs.discord

pub struct GuildEventHandler {
pub mut:
	app &context.App
}

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Event]: Register 'guild' events.")
	mut handler := &GuildEventHandler{
		app: app
	}

	app.client.on_message_create(handler.on_message_create)
	app.client.on_interaction_create(handler.on_interaction_create)
}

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
