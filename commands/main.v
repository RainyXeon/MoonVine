module commands

import context
import commands.info
import commands.utils
import commands.owner

pub fn register_commands(mut app context.App) {
	app.log_debug('[Command Register] Starting to register commands...')
	info.register_commands(mut app)
	utils.register_commands(mut app)
	owner.register_commands(mut app)
	app.log_debug('[Command Register] Finished register commands! Total: ${app.commands.data.len}')
}
