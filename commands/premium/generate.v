module premium

import context
import libs.discord
import database.models
import crypto.rand as crand
import rand
import time

pub fn new_generate_command()  context.Command {
	mut command := context.Command{
		name:              ['pm', 'generate']
		description:       'Generate a premium code!'
		category:          'Premium'
		accessableby:      [context.AccessableBy.admin]
		usage:             '<type> <number>'
		aliases:           ['pmg']
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           [
			discord.ApplicationCommandOption{
				name:        'plan'
				description: 'Avalible: daily, weekly, monthly, yearly'
				option_type: int(discord.ApplicationCommandOptionType.string)
				required:    true
				choices:     [
					discord.ApplicationCommandOptionChoice{
						name:  'Daily'
						value: 'daily'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Weekly'
						value: 'weekly'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Monthly'
						value: 'monthly'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Yearly'
						value: 'yearly'
					},
					discord.ApplicationCommandOptionChoice{
						name:  'Lifetime'
						value: 'lifetime'
					},
				]
			},
			discord.ApplicationCommandOption{
				name:        'amount'
				description: 'The amount of code you want to generate (1-50)'
				option_type: int(discord.ApplicationCommandOptionType.number)
				required:    true
				min_value:   1
				max_value:   50
			},
		]
	}
	command.execute = generate_execute
	return command
}

fn generate_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	plan_name := invocation.args[0] or { '' }
	plan_code_amount := int(invocation.args[1] or { '-1' }.int())

	if plan_name !in ['daily', 'weekly', 'monthly', 'yearly', 'lifetime'] {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', '**daily**, **weekly**, **monthly**, **yearly**, **lifetime**'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	if plan_code_amount <= 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', '**Number**'))
			.set_color(app.configs.bot.embed_color)!
		mut embeds := [embed]
		defer {
			unsafe { (&array(&embeds)).free() }
		}

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
		return true
	}

	mut codes := []string{cap: plan_code_amount}
	defer {
		unsafe { codes.free() }
	}
	expires_time := match plan_name {
		'daily' { time.now().unix_milli() + i64(86400000) }
		'weekly' { time.now().unix_milli() + i64(86400000 * 7) }
		'monthly' { time.now().unix_milli() + i64(86400000 * 30) }
		'yearly' { time.now().unix_milli() + i64(86400000 * 365) }
		'lifetime' { -1 }
		else { i64(-2) }
	}

	if expires_time == i64(-2) {
		return error("expires_time variable returns -2, something's wrong")
	}

	for codes.len < plan_code_amount {
		code_premium := generate_code()
		app.db.mutex.lock()
		mut pre_find := models.new_code_model(app.db.conn).get(code_premium) or {
			models.Code{}
		}
		not_found := pre_find.code.len == 0
		unsafe { pre_find.free() }
		if not_found {
			models.new_code_model(app.db.conn).set(models.Code{
				code:       code_premium
				plan:       plan_name
				expires_at: expires_time
			}) or {
				app.db.mutex.@unlock()
				unsafe { code_premium.free() }
				return err
			}
			codes << code_premium
		} else {
			unsafe { code_premium.free() }
		}
		app.db.mutex.@unlock()
	}

	codes_len_str := '${codes.len}'
	expires_str := if expires_time == -1 {
		'lifetime'
	} else {
		'<t:${expires_time / 1000}:F>'
	}
	desc_template := app.i18n.get(invocation.language, 'command.premium', 'gen_desc', codes_len_str, '__CODES__', '${plan_name}', expires_str)
	joined_codes := codes.join('\n')
	final_desc := desc_template.replace('__CODES__', joined_codes)
	defer {
		unsafe {
			codes_len_str.free()
			expires_str.free()
			desc_template.free()
			joined_codes.free()
			final_desc.free()
		}
	}

	embed := discord.Embed{}
		.set_author(name: app.i18n.get(invocation.language, 'command.premium', 'gen_author'))
		.set_description(final_desc)
		.set_footer(
			text: app.i18n.get(invocation.language, 'command.premium', 'gen_footer', invocation.prefix)
		)
		.set_color(app.configs.bot.embed_color)!

	mut is_create_dm_success := true
	mut get_dm := app.client.users.create_dm(invocation.user.id) or {
		is_create_dm_success = false
		discord.Channel{}
	}
	if !is_create_dm_success || !get_dm.is_dm() {
		fail_embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'command.premium', 'gen_failed'))
			.set_color(app.configs.bot.embed_color)!
		mut fail_embeds := [fail_embed]
		defer {
			unsafe { (&array(&fail_embeds)).free() }
		}
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: fail_embeds })!
		return true
	}

	mut dm_embeds := [embed]
	get_dm.send(discord.CreateMessageParams{ content: ' ', embeds: dm_embeds })!
	unsafe { (&array(&dm_embeds)).free() }

	success_embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.premium', 'gen_success'))
		.set_color(app.configs.bot.embed_color)!
	mut success_embeds := [success_embed]
	defer {
		unsafe { (&array(&success_embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: success_embeds })!
	return true
}

fn generate_code() string {
	chars := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
	raw := crand.bytes(28) or {
		rand.bytes(28) or { []u8{len: 28} }
	}

	mut out := []u8{len: 30}
	defer {
		unsafe {
			raw.free()
			out.free()
		}
	}
	mut r_idx := 0

	for i in 0 .. 30 {
		if i == 13 || i == 23 {
			out[i] = `-`
			continue
		}
		out[i] = chars[int(raw[r_idx]) % chars.len]
		r_idx++
	}
	return out.bytestr()
}
