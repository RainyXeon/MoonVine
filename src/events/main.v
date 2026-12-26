module events

import src.context
import src.events.client as client_events
import src.events.guild as guild_events
import src.events.node as node_events

pub fn initialize(mut app context.App) {
	app.log_debug('[Initialize]: [Event]: Starting to register events...')
	client_events.initialize(mut app)
	guild_events.initialize(mut app)
	node_events.initialize(mut app)	
	app.log_debug('[Initialize]: [Event]: Finished register events!')
}
