module utils

import src.context

pub fn initialize(mut app context.App) {
	app.add_commands('Utils', [
		new_prefix_command(),
		new_language_command(),
		new_song_noti_command(),
	])
}
