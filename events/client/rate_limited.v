module client

import libs.discord

pub fn (mut h ClientEventHandler) on_rate_limited(ratelimit discord.RateLimitedEvent) {
	msg := 'Client ratelimited!, OP ${ratelimit.opcode} guild ${ratelimit.meta.guild_id} retry after ${ratelimit.retry_after}'
	h.app.log_warn(msg)
	unsafe { msg.free() }
}
