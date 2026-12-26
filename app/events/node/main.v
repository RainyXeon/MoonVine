module node

import app.context

pub struct NodeEventHandler {
pub mut:
	app &context.App
}

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Event]: Register 'node' events.")
	mut handler := &NodeEventHandler{
		app: app
	}

	$for method in NodeEventHandler.methods {
		$if method.name.starts_with('on_') {
			app.log_verbose("[Initialize]: [Event]: Register '${method.name.all_after('on_')}' event in 'node' category")
			app.lunalink.$method(handler.$method)
		}
	}
}
