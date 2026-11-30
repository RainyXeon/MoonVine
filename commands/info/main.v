module info

import context

pub fn register_commands(mut app context.App) {
	app.log_debug('[Command Register] Register [Info] category commands.')
	app.add_command(new_ping_command())
	app.add_command(new_dev_command())
	app.add_command(new_invite_command())
	app.add_command(new_uptime_command())
	app.add_command(new_help_command())
	app.commands.categories << 'Info'
}
