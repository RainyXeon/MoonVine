module context

import libs.lru_cache
import libs.discord.core as discord
import app.configs
import log
import time
import libs.i18n
import app.database
import libs.ratelimits
import app.database.models
import libs.lunalink

@[heap]
pub struct App {
pub:
	configs   configs.Config
	log       &log.ThreadSafeLog = log.new_thread_safe_log()
	stopwatch time.StopWatch
	i18n      i18n.Localization
	uptime    time.StopWatch = time.new_stopwatch()
pub mut:
	client         &discord.Client = unsafe { nil }
	db             database.Database
	commands       AppCommand                             = AppCommand{}
	cache          AppCache                               = AppCache{}
	lunalink       &lunalink.Client                       = lunalink.new_client()
	avaliable_node lru_cache.Cache[string, lunalink.Node] = lru_cache.Cache[string, lunalink.Node]{}
}

pub struct AppCache {
pub mut:
	prefix         lru_cache.Cache[string, string]              = lru_cache.Cache[string, string]{}
	language       lru_cache.Cache[string, string]              = lru_cache.Cache[string, string]{}
	songnoti       lru_cache.Cache[string, bool]                = lru_cache.Cache[string, bool]{}
	guild_premium  lru_cache.Cache[string, models.GuildPremium] = lru_cache.Cache[string, models.GuildPremium]{}
	user_premium   lru_cache.Cache[string, models.UserPremium]  = lru_cache.Cache[string, models.UserPremium]{}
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
		app.log_verbose("[Initialize]: [Bot Command]: Register '${cmd.name.join('-')}' command in '${category}' category")
		app.add_command(cmd.name.join('-'), cmd)
	}
	if category !in app.commands.categories {
		app.commands.categories << category
	}
}

pub fn (mut app App) add_command(command_name string, command Command) {
	app.commands.data[command_name] = command
	if command.aliases.len != 0 {
		for a in command.aliases {
			app.commands.aliases[a] = command_name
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
	app.log.debug('[V] ' + msg)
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
