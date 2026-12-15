module main

import context
import libs.discord
import configs
import log
import time
import libs.i18n
import translation
import init

pub fn main() {
	// INFO: Setting up stop watch for speed measurement
	stopwatch := time.new_stopwatch()

	// INFO: Setting up config data
	config_data := configs.reader() or {
		eprintln('${err}')
		return
	}

	// INFO: Setting up main context
	mut trans_data := translation.get_translation()
	loc := i18n.new_localization(config_data.bot.language, trans_data)
	unsafe { free_translation_map(mut trans_data) }

	mut app := &context.App{
		client:    discord.new_class_bot_client()
		configs:   config_data
		stopwatch: stopwatch
		i18n:      loc
	}
	defer {
		unsafe { app.free() }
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
	app.client.login(config_data.bot.token)

	// INFO: Runing initial service
	init.initialize(mut app) or {
		err_msg := '${err}'
		app.log_error(err_msg)
		unsafe { err_msg.free() }
	}

	app.log_info('Finished initializing!')

	// INFO: Login client
	app.client.connect() or {
		fatal_msg := 'Bot stopped: ${err}'
		app.log_fatal(fatal_msg)
		unsafe { fatal_msg.free() }
		return
	}
}

// free_translation_map releases the temporary nested map containers returned by
// translation.get_translation() while preserving literal string values referenced by i18n.
@[unsafe]
fn free_translation_map(mut data_map i18n.TranslationLanguage) {
	unsafe {
		for _, mut cats in data_map {
			for _, mut keys in cats {
				keys.free()
			}
			cats.free()
		}
		data_map.free()
	}
}
