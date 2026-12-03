module guild

import libs.discord
import context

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

pub fn (mut h GuildEventHandler) on_interaction_create(interaction discord.InteractionCreateEvent) {
	// INFO: Preparing data with null handling
	if !interaction.is_command() {
		return
	}

	bot_language := get_guild_language(mut h.app, interaction.guild_id or { '' })

	mut user_id := 'unknown'
	if member := interaction.member {
		if user := member.user {
			user_id = user.id
		}
	} else if user := interaction.user {
		user_id = user.id
	}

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

	user_permission := if interaction.member != none {
		interaction.member.permissions
	} else {
		none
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
	is_premium := is_admin || check_premium(mut h.app, user_id)
	is_guild_premium := is_premium || check_guild_premium(mut h.app, interaction.guild_id or { '' })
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

	mut username := 'unknown'
	if member := interaction.member {
		if user := member.user {
			username = user.username
		}
	} else if user := interaction.user {
		username = user.username
	}

	h.app.log_info('[Command | Interaction] [${command_name}] used by ${username} from ${interaction.guild_id or { 'unknown' }}')

	command.execute(mut h.app, mut invocation) or {
		h.app.log_error('Failed to execute command: ${command.name.join('-')}')
		h.app.log_error('${err}')
		return
	}
}
