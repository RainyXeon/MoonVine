module info

import context
import libs.discord

pub fn new_invite_command()  context.Command {
	mut command := context.Command{
		name:              ['invite']
		description:       'Shows the invite information of the Bot'
		category:          'Info'
		accessableby:      [context.AccessableBy.member]
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           []
	}
	command.execute = invite_execute
	return command
}

fn invite_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	bot_id, bot_username := if bot := app.client.users.me.get_cached() {
		bot.id, bot.username
	} else {
		'unknown', 'unknown'
	}

	mut fields := [
		discord.EmbedField{
			name:   'ByteBlaze'
			value:  'https://github.com/RainyXeon/ByteBlaze'
			inline: false
		},
	]
	embed := discord.Embed{}
		.set_title(app.i18n.get(invocation.language, 'command.info', 'inv_title', bot_username))
		.set_description(app.i18n.get(invocation.language, 'command.info', 'inv_desc', bot_username))
		.set_fields(fields)
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color)!

	invite_url := 'https://discord.com/api/oauth2/authorize?client_id=${bot_id}&permissions=8&scope=bot%20applications.commands'
	mut buttons := [
		discord.link_button('Invite Me', invite_url),
	]
	row := discord.action_row(buttons)
	mut embeds := [embed]
	mut components := [row]
	defer {
		unsafe {
			(&array(&fields)).free()
			invite_url.free()
			(&array(&buttons)).free()
			if rc := row.components {
				(&array(&rc)).free()
			}
			(&array(&embeds)).free()
			(&array(&components)).free()
		}
	}

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds, components: components })!
	return true
}
