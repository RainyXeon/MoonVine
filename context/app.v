module context

import libs.lru_cache
import libs.discord
import configs
import log
import time
import libs.i18n
import database
import libs.ratelimits
import database.models

@[heap]
pub struct App {
pub:
	configs   configs.Config
	log       &log.ThreadSafeLog = log.new_thread_safe_log()
	stopwatch time.StopWatch
	uptime    time.StopWatch = time.new_stopwatch()
pub mut:
	i18n     i18n.Localization
	client   &discord.Client = unsafe { nil }
	db       database.Database
	commands AppCommand = AppCommand{}
	cache    AppCache   = AppCache{}
}

fn free_cached_string(s string) {
	unsafe { s.free() }
}

fn free_cached_guild_premium(gp models.GuildPremium) {
	mut g := gp
	unsafe { g.free() }
}

fn free_cached_user_premium(up models.UserPremium) {
	mut u := up
	unsafe { u.free() }
}

pub struct AppCache {
pub mut:
	prefix         lru_cache.Cache[string, string]              = lru_cache.Cache[string, string]{
		on_free: free_cached_string
	}
	language       lru_cache.Cache[string, string]              = lru_cache.Cache[string, string]{
		on_free: free_cached_string
	}
	songnoti       lru_cache.Cache[string, bool]                = lru_cache.Cache[string, bool]{}
	guild_premium  lru_cache.Cache[string, models.GuildPremium] = lru_cache.Cache[string, models.GuildPremium]{
		on_free: free_cached_guild_premium
	}
	user_premium   lru_cache.Cache[string, models.UserPremium]  = lru_cache.Cache[string, models.UserPremium]{
		on_free: free_cached_user_premium
	}
	blacklist      lru_cache.Cache[string, bool]                = lru_cache.Cache[string, bool]{}
	user_blacklist lru_cache.Cache[string, bool]                = lru_cache.Cache[string, bool]{}
}

pub struct AppCommand {
pub mut:
	data       map[string]Command           = map[string]Command{}
	categories []string                     = []string{}
	aliases    map[string]string            = map[string]string{}
	ratelimit  &ratelimits.RateLimitManager = ratelimits.new_manager(
		limit:     5
		window_ms: 5000
		sweep_ms:  30000
	)
}

pub fn (mut app App) add_commands(category string, cmds []Command) {
	app.log_debug("[Initialize]: [Bot Command]: Register '${category}' category commands.")
	for cmd in cmds {
		cmd_key := cmd.name.join('-')
		app.log_verbose("[Initialize]: [Bot Command]: Register '${cmd_key}' command in '${category}' category")
		app.add_command(cmd_key, cmd)
		unsafe { cmd_key.free() }
	}
	if category !in app.commands.categories {
		app.commands.categories << category
	}
}

pub fn (mut app App) add_command(command_name string, command Command) {
	app.commands.data[command_name] = command
	if command.aliases.len != 0 {
		for a in command.aliases {
			app.commands.aliases[a] = command_name.clone()
		}
	}
}

pub fn (app &App) log_debug(msg string) {
	if !app.configs.bot.debug_mode {
		return
	}
	app.log.debug(msg)
}

pub fn (app &App) log_verbose(msg string) {
	if !app.configs.bot.debug_mode {
		return
	}
	if !app.configs.bot.verbose_mode {
		return
	}
	app.log.debug('| V | ' + msg)
}

pub fn (app &App) log_info(msg string) {
	app.log.info(msg)
	app.log.flush()
}

pub fn (app &App) log_warn(msg string) {
	app.log.warn(msg)
	app.log.flush()
}

pub fn (app &App) log_error(msg string) {
	app.log.error(msg)
	app.log.flush()
}

pub fn (app &App) log_fatal(msg string) {
	app.log.fatal(msg)
}

// free releases base-bot resources owned by AppCache.
@[unsafe]
pub fn (mut c AppCache) free() {
	unsafe {
		c.prefix.free()
		c.language.free()
		c.songnoti.free()
		c.guild_premium.free()
		c.user_premium.free()
		c.blacklist.free()
		c.user_blacklist.free()
	}
}

// free releases registered commands, categories, and aliases owned by AppCommand.
@[unsafe]
pub fn (mut c AppCommand) free() {
	unsafe {
		for _, mut cmd in c.data {
			cmd.free()
		}
		c.data.free()
		c.categories.free()
		for _, mut target in c.aliases {
			target.free()
		}
		c.aliases.free()
		if c.ratelimit != nil {
			c.ratelimit.free()
			c.ratelimit = nil
		}
	}
}

// free releases base-bot resources owned by App (excluding libs/discord internals).
@[unsafe]
pub fn (mut app App) free() {
	unsafe {
		app.db.free()
		app.commands.free()
		app.cache.free()
		app.i18n.free()
		mut cfg := app.configs
		cfg.free()
		if app.log != nil {
			app.log.close()
			app.log.free()
			free(app.log)
		}
		free(app)
	}
}