module node

import libs.lunalink

pub fn (mut h NodeEventHandler) on_disconnect(disconnect lunalink.ClientDisconnectEvent) {
	// client.rainlink.players.forEach((player, index) => {
  //   if (player.node.options.name == node.options.name) player.destroy().catch(() => {})
  // })

	// players := disconnect.node.get_players() or { return }

	// for player in players {
	// 	player.destroy
		
	// }
	// h.app.lunalink.get_player(guild_id)
	// h.app.avaliable_node.delete(disconnect.node.config.name)
	h.app.log_warn('[LunaLink]: [Event]: Audio node [${disconnect.node.config.name}] disconnected. Code: ${disconnect.event.code} Reason: ${disconnect.event.reason}')
}