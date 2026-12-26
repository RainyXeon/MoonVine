module utils

import libs.discord.core as discord
import app.context

pub fn create_page(mut app context.App, mut invocation context.CommandInvocation, pages []discord.Embed, timeout i64, language string) ! {
	row := discord.action_row([
		discord.button(discord.ButtonStyle.secondary, app.configs.emojis.global.arrow_previous, 'back', false)
		discord.button(discord.ButtonStyle.secondary, app.configs.emojis.global.arrow_next, 'next', false)
	])

	mut page := 0

	msg_id := invocation.edit_reply(discord.EditMessageParams{
		embeds:     [pages[page].set_footer(text: '${page + 1}/${pages.len}')]
		components: [row]
	})!

	if pages.len == 0 { return }

	collector := app.client.components.create_button_collector(msg_id, discord.ComponentType.button, timeout, fn [mut invocation] (ix discord.InteractionCreateEvent) !bool {
		user := ix.user or { return error('User not exist') }
		return invocation.user.id == user.id
	})!

	collector.on_collect(fn [mut invocation, pages, row, mut page] (ix discord.InteractionCreateEvent) ! {
		ix.defer_update()!
		data := ix.data or { return error('Interaction data not found') }
		custom_id := data.custom_id or { return error('Interaction data custom_id not found') }

		if custom_id == 'back' {
			page = if page > 0 { page - 1 } else { pages.len - 1 }
		} else {
			page = if page + 1 < pages.len { page + 1 } else { 0 }
		}

		invocation.edit_reply(discord.EditMessageParams{
			embeds:     [pages[page].set_footer(text: '${page + 1}/${pages.len}')]
			components: [row]
		})!
	})

	collector.on_end(fn [mut app, mut invocation, pages, page] () ! {
		new_row := discord.action_row([
			discord.button(discord.ButtonStyle.secondary, app.configs.emojis.global.arrow_previous, 'back', true)
			discord.button(discord.ButtonStyle.secondary, app.configs.emojis.global.arrow_next, 'next', true)
		])

		invocation.edit_reply(discord.EditMessageParams{
			embeds:     [pages[page].set_footer(text: '${page + 1}/${pages.len}')]
			components: [new_row]
		})!
	})

	return
}
