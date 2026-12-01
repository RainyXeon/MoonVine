module utils

import context

pub fn register_commands(mut app context.App) {
	app.log_debug('[Command Register] Register [Utils] category commands.')
	app.add_command(new_prefix_command())
	app.add_command(new_language_command())
	app.add_command(new_song_noti_command())
	app.commands.categories << 'Utils'
}
