module client

import libs.discord.core as discord
import v.vmod

pub fn (mut h ClientEventHandler) on_ready(ready discord.ReadyEvent) {
	h.app.log_info('[Discord I-SDK]: [Event]: Logged in ${ready.user.username}!')
	manifest := vmod.decode(@VMOD_FILE) or { vmod.Manifest{} }
	h.app.client.set_presence(discord.PresenceUpdateParams{
		activities: [
			discord.new_presence_activity('v${manifest.version} | /play', discord.ActivityType.listening),
		]
	}) or {}
}
