module client

import libs.discord

pub fn (mut h ClientEventHandler) on_resumed(resumed discord.ResumedEvent) {
	trace_str := resumed.trace.str()
	msg := 'Resumed from Gateway [trace: ${trace_str}]'
	h.app.log_info(msg)
	unsafe {
		trace_str.free()
		msg.free()
	}
}
