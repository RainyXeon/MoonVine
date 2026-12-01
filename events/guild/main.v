module guild

import context
import models

pub struct GuildEventHandler {
pub mut:
	app &context.App
}

pub fn register(mut app context.App) {
	app.log_debug('[Event Register] Register [guild] events.')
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
	app.cache_mu.@rlock()
	if cached := app.guild_languages[guild_id] {
		app.cache_mu.runlock()
		return cached
	}
	app.cache_mu.runlock()

	mut resolved := app.configs.bot.language
	row := models.Language{}.get(app.db.conn, guild_id) or { models.Language{} }
	if row.language.len != 0 {
		resolved = row.language
	}

	app.cache_mu.@lock()
	app.guild_languages[guild_id] = resolved
	app.cache_mu.unlock()
	return resolved
}