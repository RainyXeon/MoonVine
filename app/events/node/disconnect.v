module node

import libs.lunalink

pub fn (mut h NodeEventHandler) on_disconnect(disconnect lunalink.ClientDisconnectEvent) {
	h.app.log_warn('[LunaLink]: [Event]: Audio node \'${disconnect.node.config.name}\' disconnected. Code: \'${disconnect.event.code}\' Reason: \'${disconnect.event.reason}\'')
}
