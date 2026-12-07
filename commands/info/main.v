module info

import context

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Bot Command]: Register 'Info' category commands.")
	app.add_command(new_ping_command())
	app.add_command(new_dev_command())
	app.add_command(new_invite_command())
	app.add_command(new_uptime_command())
	app.add_command(new_help_command())
	app.add_command(new_info_command())
	app.commands.categories << 'Info'
}
