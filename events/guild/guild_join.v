module guild

import libs.discord
import context
import database.quick
import v.vmod
import utils

pub fn (mut h GuildEventHandler) on_guild_join(guild discord.Guild) {
	is_guild_blacklisted := quick.check_guild_blacklist(mut h.app, guild.id) or {
		database_not_running(mut h.app)
		return
	}

	if is_guild_blacklisted {
		guild.leave() or {
			h.app.log_error('${err}')
			return
		}
		h.app.log_info('[Event]: [Guild Create]: Blocked guild \'${guild.name}\' from joining due to blacklist restriction')
		return
	}

	h.app.log_info('[Event]: [Guild Create]: Joined guild \'${guild.name}\' @ (${guild.id})')

	language := h.app.configs.bot.language
	prefix := h.app.configs.message_content.commands.prefix
	manifest := vmod.decode(@VMOD_FILE) or { vmod.Manifest{} }
	autofix_version := (manifest.unknown['autofix_version'] or { ['N/A'] })[0]
	codename := (manifest.unknown['codename'] or { ['N/A'] })[0]

	owner := h.app.client.users.fetch(guild.owner_id) or {
		if h.app.configs.log_channel.guild_log.len != 0 {
			guild_join(mut h.app, guild, language, 'unknown')
			return
		}
		return
	}

	owner_dm := h.app.client.users.create_dm(guild.owner_id) or {
		if h.app.configs.log_channel.guild_log.len != 0 {
			guild_join(mut h.app, guild, language, owner.username)
			return
		}
		return
	}

	bot_username := if bot := h.app.client.users.me.get_cached() {
		bot.username
	} else {
		'unknown'
	}

	embed := discord.Embed{}
		.set_author(name: h.app.i18n.get(language, 'event.guild', 'joined_title'))
		.set_description('
		  ${h.app.i18n.get(language, 'event.message', 'intro1', bot_username)}
      ${h.app.i18n.get(language, 'event.message', 'intro2')}
      ${h.app.i18n.get(language, 'event.message', 'prefix', '`${prefix}` or `/`')}
      ${h.app.i18n.get(language, 'event.message', 'help1', '`${prefix}help` or `/help`')}
      ${h.app.i18n.get(language, 'event.message', 'help2', '`${prefix}info` or `/info`')}
      ${h.app.i18n.get(language, 'event.message', 'ver', manifest.version)}
      ${h.app.i18n.get(language, 'event.message', 'djs', discord.metadata_version_string)}
      ${h.app.i18n.get(language, 'event.message', 'lavalink', autofix_version)}
      ${h.app.i18n.get(language, 'event.message', 'codename', codename)}
		'.trim_indent())
		.set_color(h.app.configs.bot.embed_color) or {
		h.app.log_error('${err}')
		return
	}

	owner_dm.send(discord.CreateMessageParams{ content: ' ', embeds: [embed] }) or {
		h.app.log_error('${err}')
		discord.Message{}
	}

	if h.app.configs.log_channel.guild_log.len != 0 {
		guild_join(mut h.app, guild, language, owner.username)
		return
	}
	return
}

fn guild_join(mut app context.App, guild discord.Guild, language string, owner_username string) {
	event_channel := app.client.channels.fetch(app.configs.log_channel.guild_log) or {
		app.log_error('${err}')
		return
	}

	if !event_channel.is_text_based() { return }
	embed := discord.Embed{}
		.set_author(name: app.i18n.get(language, 'event.guild', 'joined_title'))
		.set_fields([
      discord.EmbedField{
        name: app.i18n.get(language, 'event.guild', 'guild_name'),
        value: guild.name,
      },
      discord.EmbedField{
        name: app.i18n.get(language, 'event.guild', 'guild_id'),
        value: guild.id,
      },
      discord.EmbedField{
        name: app.i18n.get(language, 'event.guild', 'guild_owner'),
        value: '${owner_username} [ ${guild.owner_id} ]',
      },
      discord.EmbedField{
        name: app.i18n.get(language, 'event.guild', 'guild_member_count'),
        value: guild.member_count.str(),
      },
      discord.EmbedField{
        name: app.i18n.get(language, 'event.guild', 'guild_creation_date'),
        value: '<t:${utils.snowflake_timestamp_ms(guild.id) / 1000}:F>',
      },
      discord.EmbedField{
        name: app.i18n.get(language, 'event.guild', 'current_server_count'),
        value: app.client.guilds.cache.len().str(),
      },
		])
		.set_current_timestamp()
		.set_color(app.configs.bot.embed_color) or {
		app.log_error('${err}')
		return
	}

	event_channel.send(discord.CreateMessageParams{ content: ' ', embeds: [embed] }) or {
		app.log_error('${err}')
		return
	}
}
