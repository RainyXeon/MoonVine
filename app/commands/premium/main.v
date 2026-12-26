module premium

import app.context

pub fn initialize(mut app context.App) {
	app.add_commands('Premium', [
		new_list_command(),
		new_generate_command(),
		new_redeem_command(),
		new_remove_command(),
		new_profile_command(),
	])
}
