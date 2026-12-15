module premium

import context

pub fn initialize(mut app context.App) {
	mut cmds := [
		new_generate_command(),
		new_redeem_command(),
		new_remove_command(),
		new_profile_command(),
	]
	defer {
		unsafe { (&array(&cmds)).free() }
	}
	app.add_commands('Premium', cmds)
}