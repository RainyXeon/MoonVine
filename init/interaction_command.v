module init

import context
import libs.discord
import net.http
import json2

pub struct InteractionCommand {
pub mut:
	app &context.App
}

pub fn new_interaction_command(mut app context.App) &InteractionCommand {
	return &InteractionCommand{
		app: app
	}
}

pub fn (mut s InteractionCommand) initialize() ! {
	s.app.log_debug('[Initialize]: [Interaction Command]: Reading interaction definitions...')

	mut active := []context.Command{}
	defer {
		unsafe { (&array(&active)).free() }
	}

	for _, cmd in s.app.commands.data {
		if cmd.using_interaction {
			active << cmd
		}
	}

	mut payload := s.parse_engine(active)
	defer {
		unsafe { free_command_create_params(mut payload) }
	}

	bot_user := s.http_fetch_users_me()!

	if payload.len == 0 {
		s.app.log_debug('[Initialize]: [Interaction Command]: No interactions loaded. Exiting auto deploy...')
		return
	}

	s.http_deploy(bot_user.id, payload)!

	s.app.log_debug('[Initialize]: [Interaction Command]: Interactions deployed! Exiting auto deploy...')
}

fn (s &InteractionCommand) http_fetch_users_me() !discord.User {
	mut res := s.http_request(.get, '/users/@me', http.FetchConfig{}) or {
		return err
	}
	defer {
		unsafe {
			res.body.free()
			res.header.free()
		}
	}

	json_data := discord.decode_response[discord.User](res)!

	return json_data
}

fn (s &InteractionCommand) http_deploy(application_id string, commands []discord.ApplicationCommandCreateParams) ! {
	route := '/applications/${application_id}/commands'
	payload_json := json2.encode(commands)
	defer {
		unsafe {
			route.free()
			payload_json.free()
		}
	}
	mut res := s.http_request(.put, route, http.FetchConfig{
		data: payload_json
	})!
	defer {
		unsafe {
			res.body.free()
			res.header.free()
		}
	}
	if res.status_code < 200 || res.status_code >= 300 {
		return error('Deploy interactions failed (${res.status_code}): ${res.body}')
	}
}

fn (s &InteractionCommand) http_request(method http.Method, route string, override_config http.FetchConfig) !http.Response {
	mut header := http.new_header()
	header.add(.content_type, 'application/json')
	auth_val := 'Bot ' + s.app.configs.bot.token
	header.add(.authorization, auth_val)
	unsafe { auth_val.free() }

	api_url := s.app.client.api_url()
	full_url := api_url + route
	unsafe { api_url.free() }

	// /applications/${application_id}/commands
	base_fetch_config := http.FetchConfig{
		url:    full_url
		method: method
		header: header
	}

	mut final_cfg := discord.merge_fetch_config(base_fetch_config, override_config) or {
		unsafe {
			full_url.free()
			header.free()
		}
		return err
	}
	defer {
		unsafe {
			full_url.free()
			final_cfg.header.free()
		}
	}

	res := http.fetch(final_cfg) or {
		return err
	}

	return res
}

@[unsafe]
fn free_command_create_params(mut all []discord.ApplicationCommandCreateParams) {
	for item in all {
		if opts := item.options {
			mut has_generated_sub := false
			for opt in opts {
				if opt.option_type == 1 || opt.option_type == 2 {
					has_generated_sub = true
				}
				if opt.option_type == 2 {
					unsafe { opt.description.free() }
					if sub_opts := opt.options {
						unsafe { (&array(&sub_opts)).free() }
					}
				}
			}
			if has_generated_sub {
				if desc := item.description {
					unsafe { desc.free() }
				}
				unsafe { (&array(&opts)).free() }
			}
		}
	}
	unsafe { (&array(&all)).free() }
}

fn (s &InteractionCommand) parse_engine(store []context.Command) []discord.ApplicationCommandCreateParams {
	mut all := []discord.ApplicationCommandCreateParams{}
	for current in store {
		s.command_reducer(mut all, current)
	}
	return all
}

fn (s &InteractionCommand) command_reducer(mut all []discord.ApplicationCommandCreateParams, current context.Command) {
	match current.name.len {
		1 {
			all << s.single_command_maker(current)
		}
		2 {
			idx := s.find_top_command(all, current.name[0], int(current.command_type))
			if idx == -1 {
				all << s.double_command_maker(current)
			} else {
				mut opts := all[idx].options or { []discord.ApplicationCommandOption{} }
				opts << s.single_item_maker(current, 1)
				all[idx].options = opts
			}
		}
		3 {
			sub_idx := s.find_top_command(all, current.name[0], int(current.command_type))
			if sub_idx == -1 {
				all << s.triple_command_maker(current)
				return
			}

			mut top_opts := all[sub_idx].options or { []discord.ApplicationCommandOption{} }
			group_idx := s.find_subcommand_group(top_opts, current.name[1])

			if group_idx == -1 {
				top_opts << s.double_subcommand_maker(current)
			} else {
				mut group_opts := top_opts[group_idx].options or {
					[]discord.ApplicationCommandOption{}
				}
				group_opts << s.single_item_maker(current, 2)
				top_opts[group_idx].options = group_opts
			}
			all[sub_idx].options = top_opts
		}
		else {}
	}
}

fn (s &InteractionCommand) find_top_command(all []discord.ApplicationCommandCreateParams, name string, cmd_type int) int {
	for i, item in all {
		if item.name == name && (item.command_type or { 1 }) == cmd_type {
			return i
		}
	}
	return -1
}

fn (s &InteractionCommand) find_subcommand_group(opts []discord.ApplicationCommandOption, name string) int {
	for i, opt in opts {
		if opt.name == name && opt.option_type == 2 {
			return i
		}
	}
	return -1
}

fn (s &InteractionCommand) single_command_maker(current context.Command) discord.ApplicationCommandCreateParams {
	return discord.ApplicationCommandCreateParams{
		command_type: int(current.command_type)
		name:         current.name[0]
		description:  current.description
		options:      current.options
	}
}

fn (s &InteractionCommand) double_command_maker(current context.Command) discord.ApplicationCommandCreateParams {
	return discord.ApplicationCommandCreateParams{
		command_type: int(current.command_type)
		name:         current.name[0]
		description:  '${current.name[0]} commands.'
		options:      [s.single_item_maker(current, 1)]
	}
}

fn (s &InteractionCommand) single_item_maker(current context.Command, name_index int) discord.ApplicationCommandOption {
	return discord.ApplicationCommandOption{
		option_type: 1
		name:        current.name[name_index]
		description: current.description
		options:     current.options
	}
}

fn (s &InteractionCommand) triple_command_maker(current context.Command) discord.ApplicationCommandCreateParams {
	return discord.ApplicationCommandCreateParams{
		command_type: int(current.command_type)
		name:         current.name[0]
		description:  '${current.name[0]} commands.'
		options:      [s.double_subcommand_maker(current)]
	}
}

fn (s &InteractionCommand) double_subcommand_maker(current context.Command) discord.ApplicationCommandOption {
	return discord.ApplicationCommandOption{
		option_type: 2 // SubcommandGroup
		name:        current.name[1]
		description: '${current.name[1]} commands.'
		options:     [s.single_item_maker(current, 2)]
	}
}
