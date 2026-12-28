module guild

import libs.discord.core as discord

pub fn (mut h GuildEventHandler) on_voice_state_update(ev discord.VoiceStateEvent) {
	guild_id := ev.guild_id or { return }
	h.app.lunalink.update_voice_state(guild_id, ev.user_id, ev.session_id, ev.channel_id) or {
		h.app.log_error('[LunaLink]: [Voice]: Failed to update voice state for guild ${guild_id}: ${err}')
	}
}
