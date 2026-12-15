module quick

import context
import database.models

pub fn get_guild_prefix(mut app context.App, guild_id string) string {
	if guild_id.len == 0 {
		return app.configs.message_content.commands.prefix
	}

	if cache := app.cache.prefix.get(guild_id) {
		return cache
	}

	mut resolved := app.configs.message_content.commands.prefix.clone()
	app.db.mutex.@lock()
	mut row := models.new_prefix_model(app.db.conn).get(guild_id) or { models.Prefix{} }
	app.db.mutex.unlock()
	if row.prefix.len != 0 {
		unsafe { resolved.free() }
		resolved = row.prefix.clone()
	}
	unsafe { row.free() }

	app.cache.prefix.set(guild_id, resolved)
	return resolved
}

pub fn check_user_premium(mut app context.App, user_id string) bool {
	if app.cache.user_premium.get(user_id) != none {
		return true
	}

	app.db.mutex.@lock()
	mut row := models.new_user_premium_model(app.db.conn).get(user_id) or { models.UserPremium{} }
	app.db.mutex.unlock()
	if row.user_id.len != 0 {
		app.cache.user_premium.set(user_id, row)
		return true
	}
	unsafe { row.free() }

	return false
}

pub fn check_guild_premium(mut app context.App, guild_id string) bool {
	if app.cache.guild_premium.get(guild_id) != none {
		return true
	}

	app.db.mutex.@lock()
	mut row := models.new_guild_premium_model(app.db.conn).get(guild_id) or { models.GuildPremium{} }
	app.db.mutex.unlock()

	if row.guild_id.len != 0 {
		app.cache.guild_premium.set(guild_id, row)
		return true
	}
	unsafe { row.free() }

	return false
}

pub fn check_user_blacklist(mut app context.App, user_id string) !bool {
	if app.cache.user_blacklist.get(user_id) != none {
		return true
	}
	app.db.mutex.@lock()
	res := models.new_user_blacklist_model(app.db.conn).is_blacklisted(user_id)!
	app.db.mutex.unlock()

	return res
}

pub fn check_guild_blacklist(mut app context.App, guild_id string) !bool {
	if app.cache.blacklist.get(guild_id) != none {
		return true
	}

	app.db.mutex.@lock()
	res := models.new_guild_blacklist_model(app.db.conn).is_blacklisted(guild_id)!
	app.db.mutex.unlock()

	return res
}

pub fn get_guild_language(mut app context.App, guild_id string) string {
	if guild_id.len == 0 {
		return app.configs.bot.language
	}

	if cache := app.cache.language.get(guild_id) {
		return cache
	}

	mut resolved := app.configs.bot.language.clone()
	app.db.mutex.@lock()
	mut row := models.new_language_model(app.db.conn).get(guild_id) or { models.Language{} }
	app.db.mutex.unlock()
	if row.language.len != 0 {
		unsafe { resolved.free() }
		resolved = row.language.clone()
	}
	unsafe { row.free() }

	app.cache.language.set(guild_id, resolved)

	return resolved
}

pub fn get_user_premium(mut app context.App, user_id string) !models.UserPremium {
	if user := app.cache.user_premium.get(user_id) {
		return user
	}

	app.db.mutex.@lock()
	row := models.new_user_premium_model(app.db.conn).get(user_id)!
	app.db.mutex.unlock()

	app.cache.user_premium.set(user_id, row)
	return row
}

pub fn get_guild_premium(mut app context.App, guild_id string) !models.GuildPremium {
	if guild := app.cache.guild_premium.get(guild_id) {
		return guild
	}

	app.db.mutex.@lock()
	row := models.new_guild_premium_model(app.db.conn).get(guild_id)!
	app.db.mutex.unlock()

	app.cache.guild_premium.set(guild_id, row)
	return row
}