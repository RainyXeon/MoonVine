module owner

import context

pub fn initialize(mut app context.App) {
	mut cmds := [
		new_shutdown_command(),
		new_blacklist_command(),
	]
	defer {
		unsafe { (&array(&cmds)).free() }
	}
	app.add_commands('Owner', cmds)
}