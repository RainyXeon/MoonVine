module main

import context
import events
import libs.discord
import configs
import log
import time
import commands
import libs.i18n
import services
import translation

pub fn main() {
	// INFO: Setting up stop watch for speed measurement
	stopwatch := time.new_stopwatch()

	// INFO: Setting up config data
	config_data := configs.reader() or {
		eprintln('app.yml is missing')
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
	app.log_info('Booting application...')
	app.client.intents(if app.configs.message_content.enable {
		discord.GatewayIntent.default_with(.message_content)
	} else {
		discord.GatewayIntent.default_non_privileged()
	})

	// INFO: Register commands
	commands.register_commands(mut app)

	// INFO: Setting up events
	events.register(mut app)

	// INFO: Setup database

	// INFO: Runing initial service
	services.new_database_service(mut app).execute() or {
		app.log_error('${err}')
	}

	services.new_deploy_service(mut app).execute() or {
		app.log_error('[Deploy Service] Deploy failed!')
		app.log_error('${err}')
	}

	app.log_info('Finished initializing!')

	// INFO: Login client
	app.client.login(config_data.bot.token) or {
		app.log_fatal('Bot stopped: ${err}')
		return
	}
}
