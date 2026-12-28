module node

import libs.lunalink

pub fn (mut h NodeEventHandler) on_error(e lunalink.ClientErrorEvent) {
	h.app.log_error('[LunaLink]: [Event]: Audio node \'${e.node.config.name}\' error: \'${e.event.message}\'')
}
