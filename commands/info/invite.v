module info

import context
import libs.discord

pub fn new_invite_command() (string, context.Command) {
	mut command := context.Command{
		name:              ['invite']
		description:       'Shows the invite information of the Bot'
		category:          'info'
		accessableby:      context.AccessableBy.member
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
	}
	command.execute = invite_execute
	return command.name.join('-'), command
}

fn invite_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply() or { return err }

	bot_username := if app.client.users.me.cached != none {
		app.client.users.me.cached.username
	} else {
		"unknown"
	}

	bot_id := if app.client.users.me.cached != none {
		app.client.users.me.cached.id
	} else {
		"unknown"
	}

	embed := discord.Embed{}
		.set_title(app.i18n.get(invocation.language, 'command.info', 'inv_title', bot_username))
		.set_description(app.i18n.get(invocation.language, 'command.info', 'inv_desc', bot_username))
		.set_fields([
			discord.EmbedField{
				name: 'ByteBlaze',
        value: 'https://github.com/RainyXeon/ByteBlaze',
        inline: false,
			}
		])
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color) or {
		return err
	}

	row := discord.action_row([
		discord.link_button('Invite Me', "https://discord.com/api/oauth2/authorize?client_id=${bot_id}&permissions=8&scope=bot%20applications.commands")
	])

	invocation.edit_reply(discord.EditMessageParams{ content: '', embeds: [embed], components: [row] }) or {
		return err
	}
	return true
}
