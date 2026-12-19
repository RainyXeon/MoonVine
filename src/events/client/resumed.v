module client

import discord

pub fn (mut h ClientEventHandler) on_resumed(resumed discord.ResumedEvent) {
	h.app.log_info('[Event]: [Resumed]: Resumed from Gateway [trace: ${resumed.trace.str()}]')
}
