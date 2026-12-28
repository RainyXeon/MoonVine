module init

import libs.lunalink
import app.context
import app.utils

pub fn new_lunalink(mut app context.App) ! {
	user := app.client.users.me.fetch() or { return error('Failed to fetch bot data') }
	app.lunalink.set_user_id(user.id)
	app.lunalink.enable_queue_autoplay(true)
	for raw_cfg in app.configs.player.nodes {
		node_config := lunalink.NodeConfig{raw_cfg.name, raw_cfg.host, raw_cfg.port, raw_cfg.password, raw_cfg.secure, raw_cfg.client_name, raw_cfg.reconnect_delay_ms, raw_cfg.max_reconnect_attempts, raw_cfg.resume_session_id}
		app.lunalink.add_node_with_driver(node_config, utils.get_lunalink_drivers_from_name(raw_cfg.driver))
	}
	app.lunalink.connect_all() or { app.log_error('${err}') }
}
