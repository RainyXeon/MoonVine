module client

import libs.discord.core as discord

pub fn (mut h ClientEventHandler) on_disconnect(disconnect discord.GatewayDisconnectEvent) {
	h.app.log_debug('[Discord I-SDK]: [Event]: Disconnected from Gateway [code: ${disconnect.code}, reason: ${disconnect.reason}]')
}
