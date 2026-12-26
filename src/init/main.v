module init

import src.context
import src.commands
import src.events

pub fn initialize(mut app context.App) ! {
	commands.initialize(mut app)
	events.initialize(mut app)
	new_database(mut app).initialize() or {
		return error('[Initialize]: [Database]: Error: ${err}')
	}
	app.log_debug('[Initialize]: [Schedule]: [Premium]: Starting scheduler in the background...')
	new_premium_schedule(mut app.db).start()
	new_lunalink(mut app)!
	new_interaction_command(mut app).initialize() or {
		return error('[Initialize]: [Interaction Command]: Error: ${err}')
	}
}
