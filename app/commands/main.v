module commands

import app.context
import app.commands.info
import app.commands.utils
import app.commands.owner
import app.commands.premium
import app.commands.music
import app.commands.filter

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Bot Command]: Starting to register commands...')

	initializers := [
		filter.initialize
		info.initialize,
		utils.initialize,
		owner.initialize,
		premium.initialize,
		music.initialize,
	]

	for init_fn in initializers {
		init_fn(mut app)
	}

	app.log_debug('[Initialize]: [Bot Command]: Finished register commands! Total: ${app.commands.data.len}')
}
