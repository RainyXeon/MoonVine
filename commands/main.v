module commands

import context
import commands.info
import commands.utils
import commands.owner
import commands.premium

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Bot Command]: Starting to register commands...')
	info.initialize(mut app)
	utils.initialize(mut app)
	owner.initialize(mut app)
	premium.initialize(mut app)
	app.log_debug('[Initialize]: [Bot Command]: Finished register commands! Total: ${app.commands.data.len}')
}
