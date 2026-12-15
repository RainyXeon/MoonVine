module premium

import context

pub fn initialize(mut app context.App) {
	app.log_debug("[Initialize]: [Bot Command]: Register 'Premium' category commands.")
	app.add_command(new_generate_command())
	app.add_command(new_redeem_command())
	app.add_command(new_remove_command())
	app.add_command(new_profile_command())
	app.commands.categories << 'Premium'
}
