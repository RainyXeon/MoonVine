module guild

import libs.discord
import utils

pub fn (mut h GuildEventHandler) on_guild_delete(ev discord.GuildDeleteEvent) {
  if ev.unavailable or { false } {
    return
  }

  guild := ev.guild or {
    h.app.log_info('[Event]: [Guild Delete]: Left uncached guild: ${ev.id}')
    return
  }

  h.app.log_info('[Event]: [Guild Delete]: Left guild: \'${guild.name}\' (${guild.id}) — ${guild.member_count} members')

  log_channel_id := h.app.configs.log_channel.guild_log
  if log_channel_id.len == 0 {
    return
  }

  event_channel := h.app.client.channels.cache.get(log_channel_id) or {
    h.app.client.channels.fetch(log_channel_id) or {
      h.app.log_debug('${err}')
      return
    }
  }
  if !event_channel.is_text_based() {
    return
  }

  owner_name := if guild.owner_id != '' {
    owner := h.app.client.users.fetch(guild.owner_id) or { discord.User{
      username: 'Unknown'
    } }
    owner.username
  } else {
    'Unknown'
  }

  lang := h.app.configs.bot.language
  embed := discord.Embed{}
    .set_author(name: h.app.i18n.get(lang, 'event.guild', 'leave_title'))
    .set_fields([
      discord.EmbedField{
        name:  h.app.i18n.get(lang, 'event.guild', 'guild_name')
        value: guild.name
      },
      discord.EmbedField{
        name:  h.app.i18n.get(lang, 'event.guild', 'guild_id')
        value: guild.id
      },
      discord.EmbedField{
        name:  h.app.i18n.get(lang, 'event.guild', 'guild_owner')
        value: '${owner_name} [ ${guild.owner_id} ]'
      },
      discord.EmbedField{
        name:  h.app.i18n.get(lang, 'event.guild', 'guild_member_count')
        value: guild.member_count.str()
      },
      discord.EmbedField{
        name:  h.app.i18n.get(lang, 'event.guild', 'guild_creation_date')
        value: '<t:${utils.snowflake_timestamp_ms(guild.id) / 1000}:F>'
      },
      discord.EmbedField{
        name:  h.app.i18n.get(lang, 'event.guild', 'current_server_count')
        value: h.app.client.guilds.cache.len().str()
      },
    ])
    .set_current_timestamp()
    .set_color(h.app.configs.bot.embed_color) or {
    h.app.log_error('${err}')
    return
  }

  event_channel.send(discord.CreateMessageParams{
    content: ' '
    embeds:  [embed]
  }) or {
    h.app.log_error('${err}')
  }
}
