module node

import libs.lunalink

pub fn (mut h NodeEventHandler) on_raw(r lunalink.ClientRawEvent) {
	h.app.log_verbose('[LunaLink]: [Event]: Raw data from \'${r.node.config.name}\': ${r.raw}')
}
