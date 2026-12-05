module database

import context
import database.models

pub fn get_guild_prefix(mut app context.App, guild_id string) string {
	if guild_id.len == 0 {
		return app.configs.message_content.commands.prefix
	}

	if cached := app.cache.prefix.get(guild_id) {
		return cached
	}

	mut resolved := app.configs.message_content.commands.prefix
	row := models.new_prefix_model(app.db.conn).get(guild_id) or { models.Prefix{} }
	if row.prefix.len != 0 {
		resolved = row.prefix
	}

	app.cache.prefix.set(guild_id, resolved)
	return resolved
}

pub fn check_user_premium(mut app context.App, user_id string) bool {
	if app.cache.guild_premium.get(user_id) != none {
		return true
	}

	row := models.new_user_premium_model(app.db.conn).get(user_id) or { models.UserPremium{} }
	if row.user_id.len != 0 {
		return true
	}

	return false
}

pub fn check_guild_premium(mut app context.App, guild_id string) bool {
	if app.cache.guild_premium.get(guild_id) != none {
		return true
	}

	row := models.new_guild_premium_model(app.db.conn).get(guild_id) or { models.GuildPremium{} }
	if row.guild_id.len != 0 {
		return true
	}

	return false
}

pub fn check_user_blacklist(mut app context.App, user_id string) !bool {
	if app.cache.user_blacklist.get(user_id) != none {
		return true
	}

	return models.new_user_blacklist_model(app.db.conn).is_blacklisted(user_id)
}

pub fn check_guild_blacklist(mut app context.App, guild_id string) !bool {
	if app.cache.blacklist.get(guild_id) != none {
		return true
	}

	return models.new_guild_blacklist_model(app.db.conn).is_blacklisted(guild_id)
}

pub fn get_guild_language(mut app context.App, guild_id string) string {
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
