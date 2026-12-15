module info

import context
import libs.discord

pub fn new_dev_command()  context.Command {
	mut command := context.Command{
		name:              ['developer']
		description:       'Shows the developer information of the Bot (Credit)'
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
	command.execute = dev_execute
	return command
}

fn dev_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	embed := discord.Embed{}
		.set_title(app.i18n.get(invocation.language, 'command.info', 'dev_title'))
		.set_description(app.i18n.get(invocation.language, 'command.info', 'dev_desc'))
		.set_footer(text: app.i18n.get(invocation.language, 'command.info', 'dev_foot'))
		.set_color(app.configs.bot.embed_color)!

	mut buttons := [
		discord.link_button('Github (RainyXeon)', 'https://github.com/RainyXeon'),
		discord.link_button('Support Server', 'https://discord.gg/xff4e2WvVy'),
	]
	row := discord.action_row(buttons)
	mut embeds := [embed]
	mut components := [row]
	defer {
		unsafe {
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
