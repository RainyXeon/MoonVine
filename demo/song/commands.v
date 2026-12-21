module main

import libs.discord.core as discord
import libs.discord.voice

fn handle_message_command(mut app Bot, mut client discord.Client, msg discord.Message) {
	guild_id := msg.guild_id or {
		println('Hello? (no guild_id)')
		return
	}
	content := msg.content.trim_space()
	println('Hello? g=${guild_id} content="${content}"')

	app.mtx.@lock()
	self_id := app.user_id
	app.mtx.unlock()

	is_bot := msg.author.bot or { false }
	if msg.author.id == self_id || is_bot {
		return
	}
	if content == 'd!pause' {
		if mut existing := app.get_connection(guild_id) {
			existing.pause()
			client.channels.send_message(msg.channel_id, content: 'Paused.') or {}
		} else {
			client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
		}
		return
	}
	if content == 'd!resume' {
		if mut existing := app.get_connection(guild_id) {
			existing.resume()
			client.channels.send_message(msg.channel_id, content: 'Resumed.') or {}
		} else {
			client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
		}
		return
	}
	if content == 'd!stop' {
		if mut existing := app.get_connection(guild_id) {
			existing.stop()
			client.channels.send_message(msg.channel_id, content: 'Stopped.') or {}
		} else {
			client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
		}
		return
	}

	if content.starts_with('d!vol') {
		handle_vol_command(mut app, mut client, msg, guild_id, content)
		return
	}
	if content == 'd!filter clear' || content == 'd!reset' {
		handle_filter_reset_command(mut app, mut client, msg, guild_id)
		return
	}
	if content == 'd!filter' {
		handle_filter_status_command(mut app, mut client, msg, guild_id)
		return
	}
	if content.starts_with('d!eq') {
		handle_eq_command(mut app, mut client, msg, guild_id, content)
		return
	}
	if content == 'd!leave' || content == 'd!disconnect' {
		handle_leave_command(mut app, mut client, msg, guild_id)
		return
	}
	if content.starts_with('d!play') {
		handle_play_command(mut app, mut client, msg, guild_id, content)
		return
	}
	if content.starts_with('d!join') {
		handle_join_command(mut app, mut client, msg, guild_id, content)
	}
}

fn handle_vol_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string, content string) {
	expr := content.all_after('d!vol').trim_space()
	if expr == '' {
		client.channels.send_message(msg.channel_id,
			content: 'Usage: `d!vol <expr>` (e.g. `0.5`, `1.5`, `-3dB`)'
		) or {}
		return
	}
	if mut existing := app.get_connection(guild_id) {
		existing.set_volume(expr)
		client.channels.send_message(msg.channel_id, content: 'Volume queued: `${expr}`.') or {}
	} else {
		client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
	}
}

fn handle_eq_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string, content string) {
	expr := content.all_after('d!eq').trim_space()
	if expr == '' {
		client.channels.send_message(msg.channel_id,
			content: 'Usage: `d!eq <filter_expr|clear>` (e.g. `equalizer=f=100:width_type=o:w=1:g=6`)'
		) or {}
		return
	}
	if mut existing := app.get_connection(guild_id) {
		if expr == 'clear' || expr == 'off' || expr == 'reset' {
			existing.clear_eq()
			client.channels.send_message(msg.channel_id, content: 'EQ cleared.') or {}
		} else {
			existing.set_eq(expr, true)
			client.channels.send_message(msg.channel_id, content: 'EQ queued: `${expr}`.') or {}
		}
	} else {
		client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
	}
}

fn handle_filter_status_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string) {
	if mut existing := app.get_connection(guild_id) {
		descr, ok := existing.active_filter_descr()
		status := if ok && descr != '' {
			'Active (`avfilter`): `${descr}`'
		} else if descr != '' {
			'Fallback (`swr`), last attempted: `${descr}`'
		} else {
			'Fallback (`swr`), no active filter graph'
		}
		client.channels.send_message(msg.channel_id, content: status) or {}
	} else {
		client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
	}
}

fn handle_filter_reset_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string) {
	if mut existing := app.get_connection(guild_id) {
		existing.clear_filters()
		client.channels.send_message(msg.channel_id,
			content: 'Filters reset (`volume=1.0`, EQ cleared).'
		) or {}
	} else {
		client.channels.send_message(msg.channel_id, content: 'No active voice connection.') or {}
	}
}

fn handle_leave_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string) {
	app.mtx.@lock()
	app.pending_plays.delete(guild_id)
	mut existing := app.connections[guild_id] or { unsafe { nil } }
	if existing != unsafe { nil } {
		app.connections.delete(guild_id)
	}
	app.mtx.unlock()

	if mut guild := client.guilds.fetch(guild_id) {
		guild.set_voice_state(
			channel_id: none
			self_mute:  false
			self_deaf:  true
		) or {
			bot_log(.err, 'set_voice_state leave failed: ${err}')
		}
	}

	if existing != unsafe { nil } {
		existing.close()
		client.channels.send_message(msg.channel_id,
			content: 'Left voice and destroyed connection.'
		) or {}
	} else {
		client.channels.send_message(msg.channel_id, content: 'Not in a voice channel.') or {}
	}
}

fn handle_play_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string, content string) {
	rest := content.all_after('d!play').trim_space()
	parts := rest.split_nth(' ', 3)
	if parts.len < 2 || parts[0] == '' {
		client.channels.send_message(msg.channel_id,
			content: 'Usage: `d!play <channel_id> [data|file|uri] <source>`'
		) or {}
		return
	}

	vc_id := parts[0].trim_space()
	mut kind := voice.MediaKind.uri
	mut source := ''
	if parts.len >= 3 {
		tok := parts[1].trim_space()
		if parsed := voice.parse_media_kind(tok) {
			kind = parsed
			source = parts[2].trim_space()
		} else {
			source = '${tok} ${parts[2].trim_space()}'.trim_space()
		}
	} else {
		source = parts[1].trim_space()
	}
	if source == '' {
		client.channels.send_message(msg.channel_id, content: 'Missing media source.') or {}
		return
	}

	app.mtx.@lock()
	app.pending_plays[guild_id] = PendingPlay{
		kind:   kind
		source: source
	}
	app.mtx.unlock()

	mut guild := client.guilds.fetch(guild_id) or {
		bot_log(.err, 'guild fetch failed (guild=${guild_id}): ${err}')
		return
	}
	guild.set_voice_state(
		channel_id: vc_id
		self_mute:  false
		self_deaf:  true
	) or {
		client.channels.send_message(msg.channel_id, content: 'Voice join failed: ${err}') or {}
		return
	}

	if mut current := app.get_connection(guild_id) {
		if current.connected && current.channel_id == vc_id {
			app.flush_pending_play(guild_id, mut current)
		}
	}
	client.channels.send_message(msg.channel_id, content: 'Streaming `${kind}` in <#${vc_id}>.') or {}
}

fn handle_join_command(mut app Bot, mut client discord.Client, msg discord.Message, guild_id string, content string) {
	user_vc := content.all_after('d!join').trim_space()
	if user_vc == '' {
		client.channels.send_message(msg.channel_id, content: 'Usage: `d!join <channel_id>`') or {}
		return
	}

	mut guild := client.guilds.fetch(guild_id) or {
		bot_log(.err, 'guild fetch failed (guild=${guild_id}): ${err}')
		return
	}

	guild.set_voice_state(
		channel_id: user_vc
		self_mute:  false
		self_deaf:  true
	) or {
		client.channels.send_message(msg.channel_id, content: 'Voice join failed: ${err}') or {}
		return
	}

	client.channels.send_message(msg.channel_id, content: 'Join <#${user_vc}>.') or {}
}
