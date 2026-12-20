module core

import strconv

// PermissionFlagsBits enumerates Discord bitwise permission flags.
pub enum PermissionFlagsBits as u64 {
	create_instant_invite               = u64(1) << 0
	kick_members                        = u64(1) << 1
	ban_members                         = u64(1) << 2
	administrator                       = u64(1) << 3
	manage_channels                     = u64(1) << 4
	manage_guild                        = u64(1) << 5
	add_reactions                       = u64(1) << 6
	view_audit_log                      = u64(1) << 7
	priority_speaker                    = u64(1) << 8
	stream                              = u64(1) << 9
	view_channel                        = u64(1) << 10
	send_messages                       = u64(1) << 11
	send_tts_messages                   = u64(1) << 12
	manage_messages                     = u64(1) << 13
	embed_links                         = u64(1) << 14
	attach_files                        = u64(1) << 15
	read_message_history                = u64(1) << 16
	mention_everyone                    = u64(1) << 17
	use_external_emojis                 = u64(1) << 18
	view_guild_insights                 = u64(1) << 19
	connect                             = u64(1) << 20
	speak                               = u64(1) << 21
	mute_members                        = u64(1) << 22
	deafen_members                      = u64(1) << 23
	move_members                        = u64(1) << 24
	use_vad                             = u64(1) << 25
	change_nickname                     = u64(1) << 26
	manage_nicknames                    = u64(1) << 27
	manage_roles                        = u64(1) << 28
	manage_webhooks                     = u64(1) << 29
	manage_guild_expressions            = u64(1) << 30
	use_application_commands            = u64(1) << 31
	request_to_speak                    = u64(1) << 32
	manage_events                       = u64(1) << 33
	manage_threads                      = u64(1) << 34
	create_public_threads               = u64(1) << 35
	create_private_threads              = u64(1) << 36
	use_external_stickers               = u64(1) << 37
	send_messages_in_threads            = u64(1) << 38
	use_embedded_activities             = u64(1) << 39
	moderate_members                    = u64(1) << 40
	view_creator_monetization_analytics = u64(1) << 41
	use_soundboard                      = u64(1) << 42
	create_guild_expressions            = u64(1) << 43
	create_events                       = u64(1) << 44
	use_external_sounds                 = u64(1) << 45
	send_voice_messages                 = u64(1) << 46
	send_polls                          = u64(1) << 49
	use_external_apps                   = u64(1) << 50
	pin_messages                        = u64(1) << 51
	bypass_slowmode                     = u64(1) << 52
}

// has_permission checks if `raw_perms` (?string) includes the `target` permission flag.
// If `respect_admin` is true, having `.administrator` automatically returns true.
pub fn has_permission(raw_perms ?string, target PermissionFlagsBits, respect_admin bool) bool {
	perm_str := raw_perms or { return false }
	if perm_str.len == 0 {
		return false
	}

	bits := strconv.parse_uint(perm_str, 10, 64) or { return false }

	if respect_admin && (bits & u64(PermissionFlagsBits.administrator)) != 0 {
		return true
	}

	target_bits := u64(target)
	return (bits & target_bits) == target_bits
}

// has_permissions checks multiple flags at once (e.g. `[.send_messages, .embed_links]`).
pub fn has_permissions(raw_perms ?string, targets []PermissionFlagsBits, respect_admin bool) bool {
	perm_str := raw_perms or { return false }
	if perm_str.len == 0 {
		return false
	}

	bits := strconv.parse_uint(perm_str, 10, 64) or { return false }

	if respect_admin && (bits & u64(PermissionFlagsBits.administrator)) != 0 {
		return true
	}

	mut mask := u64(0)
	for flag in targets {
		mask |= u64(flag)
	}

	return (bits & mask) == mask
}
