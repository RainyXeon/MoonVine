module client

import libs.discord

pub fn (mut h ClientEventHandler) on_disconnect(disconnect discord.GatewayDisconnectEvent) {
	if !h.app.configs.bot.debug_mode {
		return
	}
	msg := 'Disconnected from Gateway [code: ${disconnect.code}, reason: ${disconnect.reason}]'
	h.app.log_debug(msg)
	unsafe { msg.free() }
}
