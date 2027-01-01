module music

import app.context
import libs.discord.core as discord
import app.utils
import math

pub fn new_nowplaying_command() context.Command {
	mut command := context.Command{
		name:              ['nowplaying']
		description:       'Display the song currently playing.'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           ['np']
		audio:             true
		using_interaction: true
		same_voice_check:  true
		options:           []
	}
	command.execute = nowplaying_execute
	return command
}

fn nowplaying_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	mut player := app.lunalink.get_player(guild_id) or {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'common', 'no_player'))
			.set_color(app.configs.bot.embed_color)

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	song := player.queue().get_current() or {
		return error_response(mut app, mut invocation, 'music', 'nowplaying_notfound', none)
	}

	extra_data := player.get() or {
		return error_response(mut app, mut invocation, 'music', 'nowplaying_notfound', none)
	}

	position := extra_data.state.position
	current_duration := utils.format_duration(u64(position))
	total_duration := utils.format_duration(u64(song.track.info.length))

	ratio := if song.track.info.length > 0 { f64(position) / f64(song.track.info.length) } else { 0.0 }
	part := int(math.clamp(math.floor(ratio * 30), 0, 30))

	thumbnail := song.track.info.artwork_url or { 'https://img.youtube.com/vi/${song.track.info.identifier}/maxresdefault.jpg' }

	field_data := [
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'player', 'author_title'),
      value: song.track.info.author,
      inline: true,
    },
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'player', 'duration_title'),
      value: total_duration,
      inline: true,
    },
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'player', 'volume_title'),
      value: extra_data.volume.str(),
      inline: true,
    },
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'player', 'queue_title'),
      value: (player.queue().len() + 1).str(),
      inline: true,
    },
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'player', 'total_duration_title'),
      value: utils.format_duration(player.queue().total_duration_ms() + song.track.info.length),
      inline: true,
    },
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'player', 'request_title'),
      value: if utils.is_snowflake(song.requester) { '<@${song.requester}>' } else { song.requester },
      inline: true,
    },
    discord.EmbedField{
      name: app.i18n.get(invocation.language, 'music', 'np_current_duration', current_duration, total_duration)
      value: '```🔴 | ${'─'.repeat(part)}🎶${'─'.repeat(30 - part)}```',
      inline: false,
    },
  ]

	embed := discord.Embed{}
		.set_author(name: app.i18n.get(invocation.language, 'music', 'np_title'))
		.set_description(utils.linkable_title(!app.configs.player.avoid_suspend, song.track.info.title, song.track.info.uri or { 'unknown' }))
		.set_color(app.configs.bot.embed_color)
		.set_thumbnail(thumbnail)
		.set_current_timestamp()
		.set_fields(field_data)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
