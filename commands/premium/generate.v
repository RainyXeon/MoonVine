module premium

import context
import libs.discord
import database.models
import crypto.rand as crand
import rand
import time

pub fn new_generate_command() (string, context.Command) {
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
	return command.name.join('-'), command
}

fn generate_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	avaliable_plans := ['daily', 'weekly', 'monthly', 'yearly', 'lifetime']
	plan_name := invocation.args[0] or { '' }
	plan_code_amount := int(invocation.args[1] or { '-1' }.int())

	if plan_name.len == 0 || plan_name !in avaliable_plans {
		plans_strings := '**' + avaliable_plans.join('**, **') + '**'
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', plans_strings))
			.set_color(app.configs.bot.embed_color)!

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	if plan_code_amount <= 0 {
		embed := discord.Embed{}
			.set_description(app.i18n.get(invocation.language, 'error', 'arg_error', '**Number**'))
			.set_color(app.configs.bot.embed_color)!

		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
		return true
	}

	mut codes := []string{cap: plan_code_amount}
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
		pre_find := models.new_code_model(app.db.conn).get(code_premium) or {
			models.Code{}
		}
		if pre_find.code.len == 0 {
			models.new_code_model(app.db.conn).set(models.Code{
				code:       code_premium
				plan:       plan_name
				expires_at: expires_time
			}) or {
				app.db.mutex.@unlock()
				return err
			}
			codes << code_premium
		}
		app.db.mutex.@unlock()
	}

	desc_template := app.i18n.get(invocation.language, 'command.premium', 'gen_desc', '${codes.len}', '__CODES__', '${plan_name}', if expires_time == -1 {
		'lifetime'
	} else {
		'<t:${expires_time / 1000}:F>'
	})
	final_desc := desc_template.replace('__CODES__', codes.join('\n'))

	embed := discord.Embed{}
		.set_author(name: app.i18n.get(invocation.language, 'command.premium', 'gen_author'))
		.set_description(final_desc)
		.set_footer(
			text: app.i18n.get(invocation.language, 'command.premium', 'gen_footer', invocation.prefix)
		)
		.set_color(app.configs.bot.embed_color)!

	fail_embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.premium', 'gen_failed'))
		.set_color(app.configs.bot.embed_color)!

	success_embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, 'command.premium', 'gen_success'))
		.set_color(app.configs.bot.embed_color)!

	mut is_create_dm_success := true
	mut get_dm := app.client.users.create_dm(invocation.user.id) or {
		is_create_dm_success = false
		discord.Channel{}
	}
	if !is_create_dm_success {
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [fail_embed] })!
		return true
	}
	if !get_dm.is_dm() {
		invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [fail_embed] })!
		return true
	}

	get_dm.send(discord.CreateMessageParams{ content: ' ', embeds: [embed] })!
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [success_embed] })!
	return true
}

fn generate_code() string {
	chars := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
	raw := crand.bytes(28) or {
		rand.bytes(28) or { []u8{len: 28} }
	}

	mut out := []u8{len: 30}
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
