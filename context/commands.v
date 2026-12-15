module context

import libs.discord
import utils

pub enum AccessableBy {
	member
	owner
	premium
	manager
	admin
	voter
	guild_premium
}

pub fn get_string_accessableby(accessableby []AccessableBy) string {
	mut res := []string{}
	defer {
		unsafe { (&array(&res)).free() }
	}

	for access in accessableby {
		match access {
			.member { res << 'Member' }
			.owner { res << 'Owner' }
			.premium { res << 'Premium' }
			.manager { res << 'Manager' }
			.admin { res << 'Admin' }
			.voter { res << 'Voter' }
			.guild_premium { res << 'GuildPremium' }
			else {
				res << 'unknown'
			}
		}
	}

	return res.join(', ')
}

pub struct CommandOptionChoiceInterface {
	name  string
	value string
}

pub struct CommandOptionInterface {
	name         string
	description  string
	required     ?bool
	type         discord.ApplicationCommandOptionType
	autocomplete ?bool
	choices      ?[]CommandOptionChoiceInterface
}

pub struct Command {
pub:
	name              []string
	description       string
	category          string
	accessableby      []AccessableBy
	usage             string
	aliases           []string
	audio             bool
	player_check      bool
	using_interaction bool
	same_voice_check  bool
	options           []discord.ApplicationCommandOption
	command_type      discord.ApplicationCommandType = discord.ApplicationCommandType.chat_input
pub mut:
	execute fn (mut app App, mut invocation CommandInvocation) !bool = default_execute
}

fn default_execute(mut app App, mut _ CommandInvocation) !bool {
	app.log_error('Command does not implement execute function yet!')
	return true
}

@[unsafe]
fn free_command_options(opts []discord.ApplicationCommandOption) {
	for opt in opts {
		if ch := opt.choices {
			unsafe { (&array(&ch)).free() }
		}
		if ct := opt.channel_types {
			unsafe { (&array(&ct)).free() }
		}
		if nested := opt.options {
			unsafe { free_command_options(nested) }
		}
	}
	unsafe { (&array(&opts)).free() }
}

// free releases arrays owned by Command.
@[unsafe]
pub fn (mut c Command) free() {
	unsafe {
		c.name.free()
		(&array(&c.accessableby)).free()
		c.aliases.free()
		free_command_options(c.options)
	}
}

pub type CommandSource = discord.InteractionCreateEvent | discord.Message

pub enum EveryoneTarget {
	everyone
	here
}

pub type MentionResult = discord.User | discord.Channel | discord.Role | EveryoneTarget

enum ReplyState {
	none
	deferred
	sent
}

pub struct ModeLang {
pub:
	enable  string
	disable string
}

pub struct CommandInvocation {
pub:
	source      CommandSource
	client      &discord.Client
	language    string
	prefix      string
	args        []string
	user        discord.User
	guild_id    ?string
	channel_id  string
	created_at  i64
	mode_lang   ModeLang
	interaction bool
pub mut:
	member      ?discord.GuildMember
	attachments []discord.Attachment
	reply_msg   ?discord.Message
	reply_state ReplyState = .none
}

// 3. Explicit constructors instead of constructor getters
pub fn CommandInvocation.from_interaction(
	app context.App,
	client &discord.Client,
	ix discord.InteractionCreateEvent,
	lang string,
	prefix string,
	args []string,
	attachments []discord.Attachment
) !CommandInvocation {
	user := ix.user or {
		member := ix.member or { return error('Interaction missing user') }
		member.user or { return error('Member missing user') }
	}
	return CommandInvocation{
		source:      ix
		client:      client
		language:    lang
		prefix:      prefix
		args:        args.clone()
		user:        user
		guild_id:    ix.guild_id
		member:      ix.member
		interaction: true
		channel_id:  ix.channel_id or { '' }
		created_at:  utils.snowflake_timestamp_ms(ix.id)
		attachments: attachments.clone()
		mode_lang:   resolve_mode_lang(app, lang)
	}
}

pub fn CommandInvocation.from_message(
	app context.App,
	client &discord.Client,
	msg discord.Message,
	lang string,
	prefix string,
	args []string
) CommandInvocation {
	return CommandInvocation{
		source:      msg
		client:      client
		language:    lang
		prefix:      prefix
		args:        args.clone()
		user:        msg.author
		guild_id:    msg.guild_id
		member:      none
		channel_id:  msg.channel_id
		created_at:  utils.snowflake_timestamp_ms(msg.id)
		attachments: msg.attachments.clone()
	}
}

// free releases invocation-owned args, attachments buffer, and cloned mode_lang strings.
@[unsafe]
pub fn (mut c CommandInvocation) free() {
	unsafe {
		c.args.free()
		(&array(&c.attachments)).free()
		c.mode_lang.enable.free()
		c.mode_lang.disable.free()
	}
}

// get_member lazily fetches and caches the guild member on demand for message commands.
pub fn (mut c CommandInvocation) get_member() ?discord.GuildMember {
	if m := c.member {
		return m
	}
	if gid := c.guild_id {
		if m := c.client.guilds.fetch_member(gid, c.user.id) {
			c.member = m
			return m
		}
	}
	return none
}

fn resolve_mode_lang(app context.App, lang string) ModeLang {
	return ModeLang{
		enable:  app.i18n.get(lang, 'global', 'enable').clone()
		disable: app.i18n.get(lang, 'global', 'disable').clone()
	}
}

// 4. Unified response methods using `match` on the sum type
pub fn (mut c CommandInvocation) send(params discord.CreateMessageParams) ! {
	match c.source {
		discord.InteractionCreateEvent {
			c.source.reply(params)!
		}
		discord.Message {
			c.reply_msg = c.source.reply(params)!
		}
	}
	c.reply_state = .sent
}

pub fn (mut c CommandInvocation) follow_up(params discord.CreateMessageParams) !discord.Message {
	match c.source {
		discord.InteractionCreateEvent {
			return c.source.follow_up(params)!
		}
		discord.Message {
			return c.source.reply(params)!
		}
	}
}

pub fn (mut c CommandInvocation) defer_reply() ! {
	if c.reply_state != .none {
		return
	}
	match c.source {
		discord.InteractionCreateEvent {
			c.source.defer_reply(true)!
		}
		discord.Message {
			bot_username := if bot := c.client.users.me.get_cached() {
				bot.username
			} else {
				'Application'
			}

			thinking := '**${bot_username}** is thinking...'
			defer {
				unsafe { thinking.free() }
			}
			c.reply_msg = c.source.reply(discord.CreateMessageParams{ content: thinking })!
		}
	}
	c.reply_state = .deferred
}

pub fn (mut c CommandInvocation) edit_reply(params discord.EditMessageParams) ! {
	if c.reply_state == .none {
		return error('Cannot edit reply before send() or defer_reply()')
	}
	match c.source {
		discord.InteractionCreateEvent {
			c.source.edit_reply(params)!
		}
		discord.Message {
			mut msg := c.reply_msg or { return error('Missing tracked reply message') }
			// Explicitly clear "thinking..." text if replacing with embeds only
			mut clean_params := params
			if embeds := clean_params.embeds {
				if embeds.len > 0 && (clean_params.content or { '' }).len == 0 {
					clean_params.content = ''
				}
			}
			c.reply_msg = msg.edit(clean_params)!
		}
	}
}

// 5. Mention parser returning `!MentionResult` instead of `{ type: ERROR, data: 'error' }`
pub fn (c &CommandInvocation) parse_mention(raw string) !MentionResult {
	if id := parse_snowflake_mention(raw, '<@', '>', true) {
		defer {
			unsafe { id.free() }
		}
		return c.client.users.fetch(id)!
	}
	if id := parse_snowflake_mention(raw, '<#', '>', false) {
		defer {
			unsafe { id.free() }
		}
		return c.client.channels.fetch(id)!
	}
	if id := parse_snowflake_mention(raw, '<@&', '>', false) {
		defer {
			unsafe { id.free() }
		}
		gid := c.guild_id or { return error('Role mentions require a guild context') }
		return c.client.guilds.fetch_role(gid, id)!
	}
	if raw == '@everyone' {
		return EveryoneTarget.everyone
	}
	if raw == '@here' {
		return EveryoneTarget.here
	}
	return error('Invalid mention format: ${raw}')
}

fn parse_snowflake_mention(input string, prefix string, suffix string, allow_bang bool) ?string {
	if !input.starts_with(prefix) || !input.ends_with(suffix) {
		return none
	}
	mut start := prefix.len
	end := input.len - suffix.len
	if allow_bang && start < end && input[start] == `!` {
		start++
	}
	id_len := end - start
	if id_len < 17 || id_len > 19 {
		return none
	}
	for i in start .. end {
		if input[i] < `0` || input[i] > `9` {
			return none
		}
	}
	return input[start..end]
}

pub fn (mut c CommandInvocation) add_attachments(items []discord.Attachment) {
	c.attachments << items
}
