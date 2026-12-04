module client

import context

pub struct ClientEventHandler {
pub mut:
	app &context.App
}

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Event]: Register \'client\' events.')

	mut handler := &ClientEventHandler{
		app: app
	}

	app.client.on_error(handler.on_error)
	app.client.on_debug(handler.on_debug)
	app.client.on_disconnect(handler.on_disconnect)
	app.client.on_rate_limited(handler.on_rate_limited)
	app.client.on_ready(handler.on_ready)
	app.client.on_reconnect(handler.on_reconnect)
	app.client.on_resumed(handler.on_resumed)
}
