module music

import app.context

pub fn initialize(mut app context.App) {
	app.add_commands('Music', [
		new_join_command(),
		new_stop_command(),
		new_play_command(),
		new_volume_command(),
		new_pause_command(),
		new_resume_command(),
		new_skip_command(),
		new_previous_command(),
	])
}
