module info

import context
import libs.discord
import strings

pub fn new_help_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['help']
		description:       'Shows the uptime information of the Bot'
		category:          'Info'
		accessableby:      [context.AccessableBy.member]
		usage:             '<command_name>'
		aliases:           ['h']
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'command'
				description: 'The command name'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    false
			},
		]
	}
	command.execute = help_execute
	return command.name.join('-'), command
}

fn help_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	bot_avatar := if app.client.users.me.cached != none {
		app.client.users.me.cached.avatar or { '' }
	} else {
		'unknown'
	}

	bot_id := if app.client.users.me.cached != none {
		app.client.users.me.cached.id
	} else {
		'unknown'
	}

	if invocation.args.len > 0 && invocation.args[0].len > 0 {
		command_help_infomation(app, mut invocation, invocation.args[0], bot_id, bot_avatar)!
		return true
	}

	embed := discord.Embed{}
		.set_thumbnail(discord.display_avatar_url(bot_id, bot_avatar, size: 2048))
		.set_author(name: app.i18n.get(invocation.language, 'command.info', 'ce_name'))
		.set_fields(field_array(app, invocation))
		.set_footer(discord.EmbedFooterParams{
			text:     '${app.i18n.get(invocation.language, 'command.info', 'ce_total')} ${app.commands.data.len}'
			icon_url: discord.display_avatar_url(bot_id, bot_avatar)
		})
		.set_color(app.configs.bot.embed_color)!

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}

fn command_help_infomation(app context.App, mut invocation context.CommandInvocation, arg string, bot_id string, bot_avatar string) ! {
	resolve_aliases := app.commands.aliases[arg.to_lower()]

	command := if resolve_aliases.len != 0 {
		app.commands.data[resolve_aliases]
	} else {
		app.commands.data[arg.to_lower()]
	}

	if command.name.len == 0 {
		embed := discord.Embed{}
			.set_title(app.i18n.get(invocation.language, 'command.info', 'ce_finder_invalid'))
			.set_description(app.i18n.get(invocation.language, 'command.info', 'ce_finder_example'))
			.set_color(app.configs.bot.embed_color)!
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return
	}

	e_string := translate_finder(app, invocation)

	command_name := if invocation.interaction {
		command.name.join(' ')
	} else {
		command.name.join('-')
	}

	e_command_usage := if command.usage.len != 0 {
		'${invocation.prefix}${command_name} ${command.usage}'
	} else {
		'${e_string.usage_none}'
	}

	e_command_desc := if command.description.len == 0 {
		e_string.des_none
	} else {
		command.description
	}

	e_slash_command := if command.using_interaction {
		e_string.slash_enable
	} else {
		e_string.slash_disable
	}

	e_command_aliases := if command.aliases.len != 0 {
		invocation.prefix + command.aliases.join(', ') + e_string.aliases_prefix
	} else {
		e_string.aliases_none
	}

	embed := discord.Embed{}
		.set_thumbnail(discord.display_avatar_url(bot_id, bot_avatar, size: 2048))
		.set_description("
			  ${e_string.name} `${command.name.join('-')}`
        ${e_string.des} `${e_command_desc}`
        ${e_string.usage} ${e_command_usage}
				${e_string.access} ${context.get_string_accessableby(command.accessableby)}
				${e_string.aliases} ${e_command_aliases}
				${e_string.slash} ${e_slash_command}
			".strip_margin())
		.set_color(app.configs.bot.embed_color)!

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return
}

fn field_array(app context.App, invocation context.CommandInvocation) []discord.EmbedField {
	mut res := []discord.EmbedField{cap: app.commands.categories.len}
	for category in app.commands.categories {
		mut total_in_cat := 0
		mut sb := strings.new_builder(128)
		mut first := true
		for _, c in app.commands.data {
			if c.category != category {
				continue
			}
			total_in_cat++
			if invocation.interaction && !c.using_interaction {
				continue
			}
			if !first {
				sb.write_string(', ')
			}
			sb.write_u8(`\``)
			sb.write_string(c.name.join('-'))
			sb.write_u8(`\``)
			first = false
		}
		res << discord.EmbedField{
			name:  '❯  ${category.to_upper()} [${total_in_cat}]'
			value: sb.str()
		}
	}
	return res
}

struct TranslateFinder {
	name           string
	des            string
	usage          string
	access         string
	aliases        string
	slash          string
	des_none       string
	usage_none     string
	aliases_prefix string
	aliases_none   string
	slash_enable   string
	slash_disable  string
}

fn translate_finder(app context.App, invocation context.CommandInvocation) TranslateFinder {
	return TranslateFinder{
		name:           app.i18n.get(invocation.language, 'command.info', 'ce_finder_name')
		des:            app.i18n.get(invocation.language, 'command.info', 'ce_finder_des')
		usage:          app.i18n.get(invocation.language, 'command.info', 'ce_finder_usage')
		access:         app.i18n.get(invocation.language, 'command.info', 'ce_finder_access')
		aliases:        app.i18n.get(invocation.language, 'command.info', 'ce_finder_aliases')
		slash:          app.i18n.get(invocation.language, 'command.info', 'ce_finder_slash')
		des_none:       app.i18n.get(invocation.language, 'command.info', 'ce_finder_des_no')
		usage_none:     app.i18n.get(invocation.language, 'command.info', 'ce_finder_usage_no')
		aliases_prefix: app.i18n.get(invocation.language, 'command.info', 'ce_finder_aliases_prefix')
		aliases_none:   app.i18n.get(invocation.language, 'command.info', 'ce_finder_aliases_no')
		slash_enable:   app.i18n.get(invocation.language, 'command.info', 'ce_finder_slash_enable')
		slash_disable:  app.i18n.get(invocation.language, 'command.info', 'ce_finder_slash_disable')
	}
}
