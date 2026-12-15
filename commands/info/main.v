module info

import context

pub fn initialize(mut app context.App) {
	mut cmds := [
		new_ping_command(),
		new_dev_command(),
		new_invite_command(),
		new_uptime_command(),
		new_help_command(),
		new_info_command(),
	]
	defer {
		unsafe { (&array(&cmds)).free() }
	}
	app.add_commands('Info', cmds)
}