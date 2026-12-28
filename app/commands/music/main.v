module music

import app.context

pub fn initialize(mut app context.App) {
	app.add_commands('Music', [
		new_music_command()
	])
}
