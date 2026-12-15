module utils

import context

pub fn initialize(mut app context.App) {
	mut cmds := [
		new_prefix_command(),
		new_language_command(),
		new_song_noti_command(),
	]
	defer {
		unsafe { (&array(&cmds)).free() }
	}
	app.add_commands('Utils', cmds)
}