module utils

import context

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Bot Command]: Register \'Utils\' category commands.')
	app.add_command(new_prefix_command())
	app.add_command(new_language_command())
	app.add_command(new_song_noti_command())
	app.commands.categories << 'Utils'
}
