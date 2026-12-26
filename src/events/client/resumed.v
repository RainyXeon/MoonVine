module client

import libs.discord.core as discord

pub fn (mut h ClientEventHandler) on_resumed(resumed discord.ResumedEvent) {
	h.app.log_info('[Discord I-SDK]: [Event]: Resumed from Gateway [trace: ${resumed.trace.str()}]')
}
