module client

import libs.discord

pub fn (mut h ClientEventHandler) on_error(err discord.GatewayError) {
	msg := '${err}'
	h.app.log_error(msg)
	unsafe { msg.free() }
}
