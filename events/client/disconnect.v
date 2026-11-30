module client

import libs.discord

pub fn (mut h ClientEventHandler) on_disconnect(disconnect discord.GatewayDisconnectEvent) {
	h.app.log_debug('Disconnected from Gateway [code: ${disconnect.code}, reason: ${disconnect.reason}]')
}
