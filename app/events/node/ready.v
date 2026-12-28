module node

import libs.lunalink

pub fn (mut h NodeEventHandler) on_ready(ready lunalink.ClientReadyEvent) {
	h.app.log_info('[LunaLink]: [Event]: Audio node \'${ready.node.config.name}\' connected.')
}
