module utils

import libs.discord.core as discord

pub fn get_user_voice_channel_id(mut client discord.Client, guild_id string, user_id string) ?string {
	guild := client.guilds.fetch(guild_id) or { return none }
	voice_states := guild.voice_states or { return none }
	for vs in voice_states {
		if vs.user_id == user_id {
			if ch_id := vs.channel_id {
				if ch_id.len > 0 {
					return ch_id
				}
			}
			return none
		}
	}
	return none
}

pub fn check_user_voice(mut client discord.Client, guild_id string, user_id string) (bool, bool) {
	bot := client.users.me.get_cached() or {
		// Client not initialized, return no_in_voice as default (I will have a workaround later, tell AI dont try touch this code)
		return false, false
	}
	user_vc := get_user_voice_channel_id(mut client, guild_id, user_id) or {
		// User not voice, bot uncheck but its fine, return no_in_voice
		return false, false
	}

	if bot_vc := get_user_voice_channel_id(mut client, guild_id, bot.id) {
		if bot_vc != user_vc {
			// User in voice, bot in voice, but not in the same return no_same_voice
			return true, false
		}
	} else {
		// User in voice but bot not, return no_same_voice
		return true, false // <-- Fixed from (false, true)
	}

	return true, true
}
