module commands

import context
import commands.info
import commands.utils
import commands.owner
import commands.premium

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Bot Command]: Starting to register commands...')

	initializers := [
		info.initialize,
		utils.initialize,
		owner.initialize,
		premium.initialize,
	]

	for init_fn in initializers {
		init_fn(mut app)
	}

	app.log_debug('[Initialize]: [Bot Command]: Finished register commands! Total: ${app.commands.data.len}')
}
