module node

import libs.lunalink

pub fn (mut h NodeEventHandler) on_closed(closed lunalink.ClientClosedEvent) {
	h.app.log_warn('[LunaLink]: [Event]: Audio node [${closed.node.config.name}] closed.')
}
