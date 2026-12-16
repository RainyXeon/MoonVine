module premium

import context

pub fn initialize(mut app context.App) {
	app.add_commands('Premium', [
		new_generate_command(),
		new_redeem_command(),
		new_remove_command(),
		new_profile_command(),
	])
}
