module info

import context
import libs.discord
import strings

pub fn new_help_command()  context.Command {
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
	return command
}

fn help_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	bot_id, bot_avatar := if bot := app.client.users.me.get_cached() {
		bot.id, bot.avatar or { '' }
	} else {
		'unknown', ''
	}

	if invocation.args.len > 0 && invocation.args[0].len > 0 {
		command_help_infomation(app, mut invocation, invocation.args[0], bot_id, bot_avatar)!
		return true
	}

	thumb_url := discord.display_avatar_url(bot_id, bot_avatar, size: 2048)
	footer_icon := discord.display_avatar_url(bot_id, bot_avatar)
	footer_text := '${app.i18n.get(invocation.language, 'command.info', 'ce_total')} ${app.commands.data.len}'
	mut fields := field_array(app, invocation)
	defer {
		unsafe {
			thumb_url.free()
			footer_icon.free()
			footer_text.free()
			for mut f in fields {
				f.name.free()
				f.value.free()
			}
			(&array(&fields)).free()
		}
	}

	embed := discord.Embed{}
		.set_thumbnail(thumb_url)
		.set_author(name: app.i18n.get(invocation.language, 'command.info', 'ce_name'))
		.set_fields(fields)
		.set_footer(discord.EmbedFooterParams{
			text:     footer_text
			icon_url: footer_icon
		})
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}

fn command_help_infomation(app context.App, mut invocation context.CommandInvocation, arg string, bot_id string, bot_avatar string) ! {
	arg_lower := arg.to_lower()
	defer {
		unsafe { arg_lower.free() }
	}
	resolve_aliases := app.commands.aliases[arg_lower]

	command := if resolve_aliases.len != 0 {
		app.commands.data[resolve_aliases]
	} else {
		app.commands.data[arg_lower]
	}

	if command.name.len == 0 {
		embed := discord.Embed{}
			.set_title(app.i18n.get(invocation.language, 'command.info', 'ce_finder_invalid'))
			.set_description(app.i18n.get(invocation.language, 'command.info', 'ce_finder_example'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return
	}

	e_string := translate_finder(app, invocation)

	command_name := if invocation.interaction {
		command.name.join(' ')
	} else {
		command.name.join('-')
	}
	defer {
		unsafe { command_name.free() }
	}

	has_usage := command.usage.len != 0
	e_command_usage := if has_usage {
		'${invocation.prefix}${command_name} ${command.usage}'
	} else {
		'${e_string.usage_none}'
	}
	defer {
		unsafe { e_command_usage.free() }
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

	has_aliases := command.aliases.len != 0
	e_command_aliases := if has_aliases {
		joined_aliases := command.aliases.join(', ')
		prefixed := invocation.prefix + joined_aliases
		res := prefixed + e_string.aliases_prefix
		unsafe {
			joined_aliases.free()
			prefixed.free()
		}
		res
	} else {
		e_string.aliases_none
	}
	defer {
		if has_aliases {
			unsafe { e_command_aliases.free() }
		}
	}

	thumb_url := discord.display_avatar_url(bot_id, bot_avatar, size: 2048)
	joined_dash := command.name.join('-')
	access_str := context.get_string_accessableby(command.accessableby)
	raw_desc := "
			  ${e_string.name} `${joined_dash}`
        ${e_string.des} `${e_command_desc}`
        ${e_string.usage} ${e_command_usage}
				${e_string.access} ${access_str}
				${e_string.aliases} ${e_command_aliases}
				${e_string.slash} ${e_slash_command}
			"
	desc := raw_desc.strip_margin()
	defer {
		unsafe {
			thumb_url.free()
			joined_dash.free()
			access_str.free()
			raw_desc.free()
			desc.free()
		}
	}

	embed := discord.Embed{}
		.set_thumbnail(thumb_url)
		.set_description(desc)
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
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
			joined := c.name.join('-')
			sb.write_string(joined)
			unsafe { joined.free() }
			sb.write_u8(`\``)
			first = false
		}
		cat_upper := category.to_upper()
		val_str := sb.str()
		unsafe { sb.free() }
		res << discord.EmbedField{
			name:  '❯  ${cat_upper} [${total_in_cat}]'
			value: val_str
		}
		unsafe { cat_upper.free() }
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
