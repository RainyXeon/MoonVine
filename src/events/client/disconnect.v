module client

import libs.discord.core as discord

pub fn (mut h ClientEventHandler) on_disconnect(disconnect discord.GatewayDisconnectEvent) {
	h.app.log_debug('[Event]: [Disconnect]: Disconnected from Gateway [code: ${disconnect.code}, reason: ${disconnect.reason}]')
}
