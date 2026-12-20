module client

import libs.discord.core as discord

pub fn (mut h ClientEventHandler) on_debug(log discord.GatewayDebugEvent) {
	h.app.log_debug('[Discord I-SDK]: ${log.message}')
}
