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
	defer {
		unsafe { (&array(&initializers)).free() }
	}

	for init_fn in initializers {
		init_fn(mut app)
	}

	done_msg := '[Initialize]: [Bot Command]: Finished register commands! Total: ${app.commands.data.len}'
	app.log_debug(done_msg)
	unsafe { done_msg.free() }
}
