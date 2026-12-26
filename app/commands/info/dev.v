module info

import app.context
import libs.discord.core as discord

pub fn new_dev_command() context.Command {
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

	row := discord.action_row([
		discord.link_button('Github (RainyXeon)', 'https://github.com/RainyXeon')
		discord.link_button('Support Server', 'https://discord.gg/xff4e2WvVy')
		discord.button(discord.ButtonStyle.primary, 'Demo Trigger Event', 'activate', false)
	])

	msg_id := invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed], components: [row] })!

	println(msg_id)

	collector := app.client.components.create_button_collector(msg_id,
		discord.ComponentType.button,
		-1,
		fn (ix discord.InteractionCreateEvent) !bool { return true })!

	collector.on_collect(fn [mut invocation] (ix discord.InteractionCreateEvent) ! {
		ix.defer_update()!
		invocation.follow_up(content: 'Hallo')!
	})

	return true

	// invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed], components: [row] })!
	// return true
}
