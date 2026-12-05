module owner

import context

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Bot Command]: Register 'Owner' category commands.")
	app.add_command(new_shutdown_command())
	app.add_command(new_blacklist_command())
	app.commands.categories << 'Owner'
}
