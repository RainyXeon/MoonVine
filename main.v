module main

import context
import libs.discord
import configs
import log
import time
import libs.i18n
import translation
import init
import libs.dave

pub fn main() {
	// INFO: Setting up stop watch for speed measurement
	stopwatch := time.new_stopwatch()

	// INFO: Setting up config data
	config_data := configs.reader() or {
		eprintln('${err}')
		return
	}

	// INFO: Setting up main context
	mut app := &context.App{
		client:    discord.new_class_bot_client()
		configs:   config_data
		stopwatch: stopwatch
		i18n:      i18n.new_localization(config_data.bot.language, translation.get_translation())
	}

	// INFO: Setting up log system
	if app.configs.bot.debug_mode {
		app.log.set_level(.debug)
	}
	app.log.set_time_format(log.TimeFormat.tf_rfc3339)
	app.log.set_full_logpath('./app.log')
	app.log.log_to_console_too()

	// INFO: Setting up client
	app.log_info('[Application]: Initializing application...')
	app.client.intents(if app.configs.message_content.enable {
		discord.GatewayIntent.default_with(.message_content)
	} else {
		discord.GatewayIntent.default_non_privileged()
	})
	app.client.login(config_data.bot.token)

	// INFO: Runing initial service
	init.initialize(mut app) or {
		app.log_error('${err}')
	}

	app.log_info('[Application]: Finished initializing!')

	// INFO: Smoke test for libdave, will be remove later
	dave.run_smoke_test() or {
		eprintln('[dave:smoke] FAILED: ${err}')
		exit(1)
	}

	// INFO: Login client
	app.client.connect() or {
		app.log_fatal('[Application]: Bot stopped: ${err}')
		return
	}
}
