module music

import app.context
import libs.discord.core as discord
import app.utils
import net.urllib
import rand
import libs.lunalink
import json2

pub fn new_play_command() context.Command {
	mut command := context.Command{
		name:              ['play']
		description:       'Play a song from url or name searching'
		category:          'Music'
		accessableby:      [.member]
		usage:             ''
		aliases:           ['p', 'pl', 'pp']
		audio:             true
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:         'search'
				description:  'The song link or name'
				option_type:  int(discord.ApplicationCommandOptionType.string)
				required:     true
				autocomplete: true
			},
		]
	}
	command.execute = play_execute
	command.autocomplete = play_autocomplete
	return command
}

fn play_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	mut value := invocation.args.join(' ')

	mut node_name := ''

	if value.len == 0 {
		return error_response(mut app, mut invocation, 'error', 'arg_missing', none)
	}

	if value.starts_with('nodeurl://') {
		parsed := urllib.parse(value) or {
			return error_response(mut app, mut invocation, 'error', 'arg_missing', none)
		}
		node_name = parsed.host
		url_q := parsed.query().get('q') or {
			return error_response(mut app, mut invocation, 'error', 'arg_missing', none)
		}
		value = url_q
	}

	if utils.has_emotes(value) {
		return error_response(mut app, mut invocation, 'command.music', 'play_emoji', none)
	}

	guild_id := invocation.guild_id or { return error('INVOCATION_MISSING_GUILD_ID') }

	user_vc := utils.get_user_voice_channel_id(mut app.client, guild_id, invocation.user.id) or {
		return error_response(mut app, mut invocation, 'error', 'no_in_voice', none)
	}

	_, user_same_voice := utils.check_user_voice(mut app.client, guild_id, invocation.user.id)

	if _ := app.lunalink.get_player(guild_id) {
		if !user_same_voice {
			return error_response(mut app, mut invocation, 'error', 'no_same_voice', none)
		}
	}

	create_player := fn [mut invocation, mut app, user_vc, guild_id, node_name] () !lunalink.PlayerHandle {
		guild := app.client.guilds.fetch(guild_id)!
		guild.set_voice_state(discord.UpdateVoiceStateParams{
			channel_id: user_vc
			self_deaf:  true
		})!
		mut player := app.lunalink.create_player(guild_id, node_name)!
		player.set_data('text_id', invocation.channel_id)
		player.set_volume(app.configs.player.default_volume)!
		return player
	}

	mut player := app.lunalink.get_player(guild_id) or {
		create_player() or {
			return error_response(mut app, mut invocation, 'error', 'no_node', err)
		}
	}

	query := if utils.is_valid_url(value) || utils.is_load_track_identifier(value) {
		value
	} else {
		'${app.configs.player.search_engine}:${value}'
	}

	result := player.node.load_tracks(query) or {
		return error_response(mut app, mut invocation, 'error', 'no_node', err)
	}

	track_list := result.tracks

	if track_list.len == 0 {
		return error_response(mut app, mut invocation, 'command.music', 'play_match')
	}

	match result.load_type {
		.track, .search {
			player.enqueue(track_list[0], invocation.user.id)!
			key_type := if result.load_type == lunalink.LoadType.search {
				'play_result'
			} else {
				'play_track'
			}
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.music', key_type,
					utils.linkable_title(!app.configs.player.avoid_suspend, track_list[0].info.title, track_list[0].info.uri or { 'unknown' }),
					utils.convert_time(track_list[0].info.length),
					'<@${invocation.user.id}>'))
				.set_color(app.configs.bot.embed_color)

			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}
		.playlist {
			player.enqueue_many(track_list, invocation.user.id)!
			embed := discord.Embed{}
				.set_description(app.i18n.get(invocation.language, 'command.music', 'play_playlist',
					utils.linkable_title(true, track_list[0].info.title, query),
					utils.convert_time(utils.total_duration(track_list)),
					track_list.len.str(),
					'<@${invocation.user.id}>'))
				.set_color(app.configs.bot.embed_color)

			invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
			return true
		}
	}

	return true
}

fn error_response(mut app context.App, mut invocation context.CommandInvocation, section string, key string, err ?IError) !bool {
	if e := err {
		app.log_error('Command Error: ${e}')
	}

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, section, key))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}

fn autocomplete_quick_answer(interaction discord.InteractionCreateEvent, name string, value string) !bool {
	interaction.autocomplete([discord.ApplicationCommandOptionChoice{ name: name, value: value }])!
	return true
}

fn play_autocomplete(mut app context.App, interaction discord.InteractionCreateEvent, _ string) !bool {
	interaction_data := interaction.data or {
		return autocomplete_quick_answer(interaction, 'Error, cannot resolve interaction data', 'x')
	}

	options_data := interaction_data.options or {
		return autocomplete_quick_answer(interaction, 'Error, cannot resolve option data', 'x')
	}

	if options_data.len == 0 {
		return autocomplete_quick_answer(interaction, 'Error, option data not found', 'x')
	}

	option_data_access := options_data[0]
	mut option_value := (option_data_access.value or { json2.Any('') }).str()

	if option_value.len == 0 {
		option_value = rand.element(app.configs.player.autocomplete_search) or { utils.song_default_search_artist }
	}

	if option_value.starts_with('https://') || option_value.starts_with('http://') || utils.is_load_track_identifier(option_value) {
		return autocomplete_quick_answer(interaction, option_value, option_value)
	}

	node := app.lunalink.best_node() or {
		return autocomplete_quick_answer(interaction, 'Error: no audio node available', option_value)
	}

	search_res := node.load_tracks(app.configs.player.search_engine + ':' + option_value)!
	tracks := search_res.tracks

	if tracks.len == 0 {
		return autocomplete_quick_answer(interaction, 'Error: no song matches', option_value)
	}

	mut response := []discord.ApplicationCommandOptionChoice{}

	for i, x in tracks {
		if i >= 10 {
			break
		}

		mut params := urllib.new_values()
		params.set('q', x.info.uri or { '${x.info.author} - ${x.info.title}' })

		u := urllib.URL{
			scheme:    'nodeurl'
			host:      urllib.path_escape(node.config.name)
			path:      '/'
			raw_query: params.encode()
		}

		response << discord.ApplicationCommandOptionChoice{
			name:  if x.info.title.len > 0 { x.info.title } else { 'Unknown track name' }
			value: u.str()
		}
	}

	interaction.autocomplete(response)!
	return true
}
