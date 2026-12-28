module guild

import libs.discord.core as discord

pub fn (mut h GuildEventHandler) on_voice_server_update(ev discord.VoiceServerEvent) {
	guild_id := ev.guild_id or { return }
	h.app.lunalink.update_voice_server(guild_id, ev.token, ev.endpoint)
}
