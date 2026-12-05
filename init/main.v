module init

import context
import commands
import events

pub fn initialize(mut app context.App) ! {
	commands.initialize(mut app)
	events.initialize(mut app)
	new_database(mut app).initialize() or {
		return error('[Initialize]: [Database]: Error: ${err}')
	}
	new_interaction_command(mut app).initialize() or {
		return error('[Initialize]: [Interaction Command]: Error: ${err}')
	}
}
