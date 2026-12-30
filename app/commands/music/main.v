module music

import app.context

pub fn initialize(mut app context.App) {
	app.add_commands('Music', [
		new_join_command(),
		new_leave_command(),
		new_play_command(),
	])
}
