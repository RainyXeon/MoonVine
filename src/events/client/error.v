module client

import libs.discord.core as discord

pub fn (mut h ClientEventHandler) on_error(err discord.GatewayError) {
	h.app.log_error('[Discord I-SDK]: [Event]: Error ${err}')
}
