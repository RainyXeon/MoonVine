module guild

import context
import database.models

pub struct GuildEventHandler {
pub mut:
	app &context.App
}

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Event]: Register \'guild\' events.')
	mut handler := &GuildEventHandler{
		app: app
	}

	app.client.on_message_create(handler.on_message_create)
	app.client.on_interaction_create(handler.on_interaction_create)
}

fn get_guild_language(mut app context.App, guild_id string) string {
	if guild_id.len == 0 {
		return app.configs.bot.language
	}

	if cached := app.cache.language.get(guild_id) {
		return cached
	}

	mut resolved := app.configs.bot.language
	row := models.new_language_model(app.db.conn).get(guild_id) or { models.Language{} }
	if row.language.len != 0 {
		resolved = row.language
	}

	app.cache.language.set(guild_id, resolved)

	return resolved
}
