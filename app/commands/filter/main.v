module filter

import app.context

pub fn initialize(mut app context.App) {
	app.add_commands('Filter', [
		new_filter_command(),
		new_bassboost_command(),
		new_earrape_command(),
		new_reset_command(),
		new_pitch_command(),
		new_rate_command(),
		new_speed_command(),
		new_superbass_command(),
		new_television_command(),
		new_equalizer_command()
	])
}
