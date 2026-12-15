module init

import context
import commands
import events

pub fn initialize(mut app context.App) ! {
	commands.initialize(mut app)
	events.initialize(mut app)
	mut db_init := new_database(mut app)
	defer {
		unsafe { free(db_init) }
	}
	db_init.initialize() or {
		return error('[Initialize]: [Database]: Error: ${err}')
	}
	app.log_debug('[Initialize]: [Schedule]: [Premium]: Starting scheduler in the background...')
	new_premium_schedule(mut app.db).start()
	mut ic_init := new_interaction_command(mut app)
	defer {
		unsafe { free(ic_init) }
	}
	ic_init.initialize() or {
		return error('[Initialize]: [Interaction Command]: Error: ${err}')
	}
}
