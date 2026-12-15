module client

import libs.discord

pub fn (mut h ClientEventHandler) on_ready(ready discord.ReadyEvent) {
	msg := 'Logged in ${ready.user.username}!'
	h.app.log_info(msg)
	unsafe { msg.free() }

	mut activities := [
		discord.new_presence_activity('ALPHA | /play', discord.ActivityType.listening),
	]
	defer {
		unsafe { (&array(&activities)).free() }
	}
	h.app.client.set_presence(discord.PresenceUpdateParams{
		activities: activities
	}) or {}
}
