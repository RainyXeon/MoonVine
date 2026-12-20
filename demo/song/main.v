module main

import libs.discord.core as discord
import libs.discord.voice
import os

fn main() {
	token := os.getenv('TEST_BOT_TOKEN')
	if token == '' {
		bot_log(.err, 'Set TEST_BOT_TOKEN first')
		exit(1)
	}

	mut app := &Bot{}
	mut client := discord.new_class_bot_client()
	client.intents(discord.GatewayIntent.default_with(.message_content))
	client.login(token)

	client.on_ready(fn [mut app] (ev discord.ReadyEvent) {
		app.mtx.@lock()
		app.user_id = ev.user.id
		app.mtx.unlock()
		bot_log(.info, 'logged in as ${ev.user.username} — use `d!join <channel_id>`, `d!play <channel_id> [data|file|uri] <source>`, `d!vol <expr>`, or `d!eq <expr|clear>`')
	})

	client.on_voice_state_update(fn [mut app] (ev discord.VoiceStateEvent) {
		guild_id := ev.guild_id or { '' }
		channel_id := ev.channel_id or { '' }
		key := '${guild_id}:${ev.user_id}'

		app.mtx.@lock()
		if channel_id == '' {
			app.user_channels.delete(key)
		} else {
			app.user_channels[key] = channel_id
		}

		is_self := ev.user_id == app.user_id
		mut old_conn := &voice.VoiceConnection(unsafe { nil })
		if is_self {
			mut cfg := app.configs[guild_id]
			cfg.guild_id = guild_id
			cfg.channel_id = channel_id
			cfg.user_id = ev.user_id
			cfg.session_id = ev.session_id
			app.configs[guild_id] = cfg
			if channel_id == '' {
				app.pending_plays.delete(guild_id)
				if existing := app.connections[guild_id] {
					old_conn = existing
					app.connections.delete(guild_id)
				}
			}
		}
		app.mtx.unlock()

		if old_conn != unsafe { nil } {
			old_conn.close()
		}
	})

	client.on_voice_server_update(fn [mut app] (ev discord.VoiceServerEvent) {
		guild_id := ev.guild_id or { return }
		endpoint := ev.endpoint or { return }

		app.mtx.@lock()
		mut cfg := app.configs[guild_id]
		cfg.guild_id = guild_id
		cfg.token = ev.token
		cfg.endpoint = endpoint
		app.configs[guild_id] = cfg
		app.mtx.unlock()

		app.maybe_connect(guild_id)
	})

	client.on_message_create(fn [mut app, mut client] (msg discord.Message) {
		handle_message_command(mut app, mut client, msg)
	})

	client.connect() or {
		bot_log(.err, 'client stopped: ${err}')
		exit(1)
	}
}
