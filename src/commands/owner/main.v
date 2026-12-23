module owner

import src.context

pub fn initialize(mut app context.App) {
	app.add_commands('Owner', [
		new_shutdown_command(),
		new_blacklist_command(),
		new_host_command(),
	])
}
