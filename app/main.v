module main

import app.context
import libs.discord.core as discord
import app.configs
import log
import time
import libs.i18n
import app.translation
import app.init
import v.vmod
import libs.discord.dave
import libs.ffmpeg

pub fn main() {
	// INFO: Setting up stop watch for speed measurement
	stopwatch := time.new_stopwatch()

	// INFO Smoke test for ffmpeg, will remove later
	ffmpeg.smoke() or {
		eprintln('[ffmpeg] audio pipeline smoke check failed: ${err}')
		exit(1)
	}

	// INFO: Smoke test for libdave, will remove later
	dave.run_smoke_test() or {
		eprintln('[dave:smoke] FAILED: ${err}')
		exit(1)
	}

	// INFO: Print copy right infomation for application, set Proprietary for printing all rights reserved
	manifest := vmod.decode(@VMOD_FILE) or { vmod.Manifest{} }
	app_name := if manifest.name != '' { manifest.name } else { 'N/A' }
	app_license := if manifest.license != '' { manifest.license } else { 'N/A' }
	app_author := if manifest.author != '' { manifest.author } else { 'N/A' }
	app_desc := if manifest.description != '' {
		manifest.description
	} else {
		'"A versatile and powerful music bot for Discord that brings rhythm and melody to your server. '
	}
	if app_license != 'Proprietary' {
		println('Copyright (c) 2026 ${app_author} | ${app_name} | License: ${app_license}')
	} else {
		println('Copyright (c) 2026 ${app_author}. All rights reserved.')
	}
	println('')
	println('Welcome to ${app_name}!')
	println(app_desc)
	println('')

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
	app.log_info('[Application]: Initializing ${app_name}...')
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

	// INFO: Login client
	app.client.connect() or {
		app.log_fatal('[Application]: Bot stopped: ${err}')
		return
	}
}
