module context

import libs.discord
import configs
import log
import time
import libs.i18n
import database
import models
import sync

@[heap]
pub struct App {
pub:
	client    &discord.Client = unsafe { nil }
	configs   configs.Config
	log       &log.ThreadSafeLog = log.new_thread_safe_log()
	stopwatch time.StopWatch
	i18n      i18n.Localization
	uptime    time.StopWatch = time.new_stopwatch()
pub mut:
	db              database.Database
	commands        AppCommand        = AppCommand{}
	guild_prefixes  map[string]string = map[string]string{}
	guild_languages map[string]string = map[string]string{}
	cache_mu        sync.RwMutex
}

pub struct AppCommand {
pub mut:
	data       map[string]Command = map[string]Command{}
	categories []string           = []string{}
	aliases    map[string]string  = map[string]string{}
}

pub fn (mut app App) add_command(command_name string, command Command) {
	app.commands.data[command_name] = command
	if command.aliases.len != 0 {
		for a in command.aliases {
			app.commands.aliases[a] = command_name
		}
	}
}

// get_guild_prefix returns the guild's prefix from the in-memory cache,
// falling back to the database on a cache miss and then the default prefix.
pub fn (mut app App) get_guild_prefix(guild_id string) string {
	if guild_id.len == 0 {
		return app.configs.message_content.commands.prefix
	}
	app.cache_mu.@rlock()
	if cached := app.guild_prefixes[guild_id] {
		app.cache_mu.runlock()
		return cached
	}
	app.cache_mu.runlock()

	mut resolved := app.configs.message_content.commands.prefix
	row := models.Prefix{}.get(app.db.conn, guild_id) or { models.Prefix{} }
	if row.prefix.len != 0 {
		resolved = row.prefix
	}

	app.cache_mu.@lock()
	app.guild_prefixes[guild_id] = resolved
	app.cache_mu.unlock()
	return resolved
}

pub fn (mut app App) set_guild_prefix(guild_id string, new_prefix string) !bool {
	is_new := models.Prefix{}.set(app.db.conn, guild_id, new_prefix)!
	app.cache_mu.@lock()
	app.guild_prefixes[guild_id] = new_prefix
	app.cache_mu.unlock()
	return is_new
}

// get_guild_language returns the guild's language from the in-memory cache,
// falling back to the database on a cache miss and then the default language.
pub fn (mut app App) get_guild_language(guild_id string) string {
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

pub fn (mut app App) set_guild_language(guild_id string, new_language string) !bool {
	is_new := models.Language{}.set(app.db.conn, guild_id, new_language)!
	app.cache_mu.@lock()
	app.guild_languages[guild_id] = new_language
	app.cache_mu.unlock()
	return is_new
}

pub fn (mut app App) log_debug(msg string) {
	if !app.configs.bot.debug_mode {
		return
	}
	app.log.debug(msg)
}

pub fn (mut app App) log_info(msg string) {
	app.log.info(msg)
	app.log.flush()
}

pub fn (mut app App) log_warn(msg string) {
	app.log.warn(msg)
	app.log.flush()
}

pub fn (mut app App) log_error(msg string) {
	app.log.error(msg)
	app.log.flush()
}

pub fn (mut app App) log_fatal(msg string) {
	app.log.fatal(msg)
}
