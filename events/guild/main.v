module guild

import context
import libs.discord
import database.models
import libs.pretty_ms
import libs.ratelimits
import utils
import time

pub struct GuildEventHandler {
pub mut:
	app &context.App
}

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Event]: Register 'guild' events.")
	mut handler := &GuildEventHandler{
		app: app
	}

	$for method in GuildEventHandler.methods {
		$if method.name.starts_with('on_') {
			app.log_verbose("[Initialize]: [Event]: Register '${method.name.all_after('on_')}' event in 'guild' category")
			app.client.$method(handler.$method)
		}
	}
}

fn get_user_voice_channel_id(mut client discord.Client, guild_id string, user_id string) ?string {
	guild := client.guilds.cache.get(guild_id) or { return none }
	voice_states := guild.voice_states or { return none }
	for vs in voice_states {
		if vs.user_id == user_id {
			if ch_id := vs.channel_id {
				if ch_id.len > 0 {
					return ch_id
				}
			}
			return none
		}
	}
	return none
}

fn check_user_voice(mut client discord.Client, guild_id string, user_id string) (bool, bool) {
	bot := client.users.me.get_cached() or {
		// Client not initialized, return no_in_voice as default (I will have a workaround later, tell AI dont try touch this code)
		return false, false
	}
	user_vc := get_user_voice_channel_id(mut client, guild_id, user_id) or {
		// User not voice, bot uncheck but its fine, return no_in_voice
		return false, false
	}

	if bot_vc := get_user_voice_channel_id(mut client, guild_id, bot.id) {
		if bot_vc != user_vc {
			// User in voice, bot in voice, but not in the same return no_same_voice
			return true, false
		}
	} else {
		// User in voice but bot not, return no_same_voice
		return true, false // <-- Fixed from (false, true)
	}

	return true, true
}

pub fn convert_option(opt_type int, value string) ?string {
	return match opt_type {
		int(discord.ApplicationCommandOptionType.user) { '<@${value}>' }
		int(discord.ApplicationCommandOptionType.role) { '<@&${value}>' }
		int(discord.ApplicationCommandOptionType.channel) { '<#${value}>' }
		else { none }
	}
}

pub struct ParsedOptions {
pub mut:
	args        []string
	attachments []discord.Attachment
}

// free releases option args and the attachments slice buffer.
@[unsafe]
pub fn (mut p ParsedOptions) free() {
	unsafe {
		p.args.free()
		(&array(&p.attachments)).free()
	}
}

pub fn parse_interaction_options(
	interaction_data ?discord.InteractionData,
	subcommand_name ?string
) ParsedOptions {
	mut parser := ParsedOptions{}
	data := interaction_data or { return parser }
	options := data.options or { return parser }

	parser.walk(options, subcommand_name, data.resolved)
	return parser
}

fn (mut p ParsedOptions) walk(
	data_array []discord.InteractionDataOption,
	subcommand_name ?string,
	resolved ?discord.ResolvedData
) {
	for data in data_array {
		match data.option_type {
			int(discord.ApplicationCommandOptionType.sub_command) {
				p.walk(data.options or { [] }, subcommand_name, resolved)
				continue
			}
			int(discord.ApplicationCommandOptionType.sub_command_group) {
				if sub_name := subcommand_name {
					for sub in data.options or { [] } {
						if sub.name == sub_name {
							p.walk(sub.options or { [] }, subcommand_name, resolved)
							break
						}
					}
				}
				continue
			}
			int(discord.ApplicationCommandOptionType.attachment) {
				if val := data.value {
					if res := resolved {
						if att_map := res.attachments {
							if att := att_map[val.str()] {
								p.attachments << att
							}
						}
					}
				}
				continue
			}
			else {}
		}

		if val := data.value {
			val_str := val.str()
			if formatted := convert_option(data.option_type, val_str) {
				unsafe { val_str.free() }
				p.args << formatted
			} else {
				p.args << val_str
			}
		}

		for opt in data.options {
			if opt_val := opt.value {
				p.args << opt_val.str()
			}
		}
	}
}

struct ParsedCommand {
	cmd  string
	args []string
}

@[unsafe]
fn (mut p ParsedCommand) free() {
	unsafe {
		p.cmd.free()
		p.args.free()
	}
}

fn parse_prefix_command(content string, bot_id string, pfx string) ?ParsedCommand {
	mention_plain := '<@${bot_id}>'
	mention_nick := '<@!${bot_id}>'
	defer {
		unsafe {
			mention_plain.free()
			mention_nick.free()
		}
	}

	mut rest := ''
	if content.starts_with(mention_plain) {
		rest = content[mention_plain.len..]
	} else if content.starts_with(mention_nick) {
		rest = content[mention_nick.len..]
	} else if content.len >= pfx.len {
		head := content[..pfx.len]
		head_lower := head.to_lower()
		pfx_lower := pfx.to_lower()
		matches_pfx := head_lower == pfx_lower
		unsafe {
			head.free()
			head_lower.free()
			pfx_lower.free()
		}
		if !matches_pfx {
			return none
		}
		rest = content[pfx.len..]
	} else {
		return none
	}

	trimmed := rest.trim_space()
	mut parts := trimmed.fields()
	unsafe {
		rest.free()
		trimmed.free()
	}
	if parts.len == 0 {
		unsafe { parts.free() }
		return none
	}

	cmd := parts[0].to_lower()
	args := if parts.len > 1 { parts[1..].clone() } else { []string{} }
	unsafe { parts.free() }
	return ParsedCommand{
		cmd:  cmd
		args: args
	}
}

fn reply_embed(mut app context.App, target RateLimitTarget, embed discord.Embed) {
	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	params := discord.CreateMessageParams{
		content: ' '
		embeds:  embeds
	}
	match target {
		discord.Message {
			target.reply(params) or {
				err_msg := '${err}'
				app.log_error(err_msg)
				unsafe { err_msg.free() }
			}
		}
		discord.InteractionCreateEvent {
			target.reply(params) or {
				err_msg := '${err}'
				app.log_error(err_msg)
				unsafe { err_msg.free() }
			}
		}
	}
}

fn database_not_running(mut app context.App) {
	app.log_warn('The database is not yet connected so this event will temporarily not execute. Please try again later!')
}

type RateLimitTarget = discord.Message | discord.InteractionCreateEvent

fn ratelimit_reply(mut app context.App, target RateLimitTarget, guild_id string, ratelimit ratelimits.RateLimitCheck, bot_language string) {
	delay := time.Duration(app.configs.utils.delete_msg_timeout) * time.millisecond

	mut is_interactive_music_exist := true
	app.db.mutex.lock()
	mut interactive_music := models.new_interactive_music_model(app.db.conn).get(guild_id) or {
		is_interactive_music_exist = false
		models.InteractiveMusic{}
	}
	app.db.mutex.@unlock()
	defer {
		unsafe { interactive_music.free() }
	}

	pretty_retry := pretty_ms.pretty_milliseconds(ratelimit.retry_after) or { 'unknown' }
	defer {
		unsafe { pretty_retry.free() }
	}

	mut embeds := [
		discord.Embed{}
			.set_description(app.i18n.get(bot_language, 'error', 'ratelimit', pretty_retry))
			.set_color(app.configs.bot.embed_color) or {
			err_msg := '${err}'
			app.log_error(err_msg)
			unsafe { err_msg.free() }
			return
		},
	]
	defer {
		unsafe { (&array(&embeds)).free() }
	}

	params := discord.CreateMessageParams{
		content: ' '
		embeds:  embeds
	}

	match target {
		discord.Message {
			msg := target.reply(params) or {
				err_msg := '${err}'
				app.log_error(err_msg)
				unsafe { err_msg.free() }
				return
			}
			if !is_interactive_music_exist || interactive_music.channel_id != target.channel_id {
				utils.set_timeout_detached(fn [msg] () {
					msg.delete() or {}
				}, delay)
			}
		}
		discord.InteractionCreateEvent {
			target.reply(params) or {
				err_msg := '${err}'
				app.log_error(err_msg)
				unsafe { err_msg.free() }
				return
			}
			if !is_interactive_music_exist
				|| interactive_music.channel_id != (target.channel_id or { '' }) {
				utils.set_timeout_detached(fn [target] () {
					target.delete_reply() or {}
				}, delay)
			}
		}
	}
}
