module client

import libs.discord

pub fn (mut h ClientEventHandler) on_debug(log discord.GatewayDebugEvent) {
	if !h.app.configs.bot.debug_mode {
		return
	}
	msg := '[Discord I-SDK]: ${log.message}'
	h.app.log_debug(msg)
	unsafe { msg.free() }
}
