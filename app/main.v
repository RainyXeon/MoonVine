module main

import app.context
import libs.discord.core as discord
import app.configs
import log
import time
import libs.i18n
import app.translation
import app.init
import libs.discord.dave
import libs.ffmpeg
import os

pub fn main() {
	// Smoke test for ffmpeg, will remove later
	report := ffmpeg.smoke() or {
		eprintln('[ffmpeg] audio pipeline smoke check failed: ${err}')
		exit(1)
	}
	if '--check-ffmpeg' in os.args {
		println('[ffmpeg] OK (avutil=${report.libavutil_version}, swr=${report.libswresample_version}, avcodec=${report.libavcodec_version}, avformat=${report.libavformat_version}, avfilter=${report.libavfilter_version}, opus_packets=${report.opus_packets_encoded})')
		return
	}

	// INFO: Smoke test for libdave, will remove later
	dave.run_smoke_test() or {
		eprintln('[dave:smoke] FAILED: ${err}')
		exit(1)
	}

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

	// INFO: Login client
	app.client.connect() or {
		app.log_fatal('[Application]: Bot stopped: ${err}')
		return
	}
}
