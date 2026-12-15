module client

import libs.discord

pub fn (mut h ClientEventHandler) on_reconnect(reconnect discord.GatewayReconnectEvent) {
	msg := 'Reconnect from Gateway [attempt: ${reconnect.attempt}, session_id: ${reconnect.session_id}]'
	h.app.log_info(msg)
	unsafe { msg.free() }
}
