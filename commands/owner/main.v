module owner

import context

pub fn register_commands(mut app context.App) {
	app.log_debug('[Command Register] Register [Owner] category commands.')
	app.add_command(new_shutdown_command())
	app.commands.categories << 'Owner'
}
