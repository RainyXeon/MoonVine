module client

import src.context

pub struct ClientEventHandler {
pub mut:
	app &context.App
}

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Event]: Register 'client' events.")

	mut handler := &ClientEventHandler{
		app: app
	}

	$for method in ClientEventHandler.methods {
		$if method.name.starts_with('on_') {
			app.log_verbose("[Initialize]: [Event]: Register '${method.name.all_after('on_')}' event in 'client' category")
			app.client.$method(handler.$method)
		}
	}
}
