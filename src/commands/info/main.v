module info

import src.context

pub fn initialize(mut app context.App) {
	app.add_commands('Info', [
		new_ping_command(),
		new_dev_command(),
		new_invite_command(),
		new_uptime_command(),
		new_help_command(),
		new_info_command(),
	])
}
