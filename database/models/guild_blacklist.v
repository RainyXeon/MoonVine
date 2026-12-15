module models

import orm

@[table: 'guild_blacklist']
pub struct GuildBlacklist {
pub mut:
	guild_id string @[primary; sql_type: 'VARCHAR(191)']
}

pub struct GuildBlacklistRepo {
	Repo[GuildBlacklist]
}

pub fn new_guild_blacklist_model(conn orm.Connection) GuildBlacklistRepo {
	return GuildBlacklistRepo{
		Repo: Repo[GuildBlacklist]{conn}
	}
}

// Add a guild to the blacklist (inserts row if not already present)
pub fn (this GuildBlacklistRepo) add(target_guild_id string) ! {
	mut existing := sql this.conn {
		select from GuildBlacklist where guild_id == target_guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if !has_existing {
		data := GuildBlacklist{
			guild_id: target_guild_id
		}
		sql this.conn {
			insert data into GuildBlacklist
		}!
	}
}

// Remove a guild from the blacklist
pub fn (this GuildBlacklistRepo) remove(target_guild_id string) ! {
	sql this.conn {
		delete from GuildBlacklist where guild_id == target_guild_id
	}!
}

// Convenience toggle/setter matching your other models' `set` API
pub fn (bl GuildBlacklistRepo) set(target_guild_id string, is_blacklisted bool) ! {
	if is_blacklisted {
		bl.add(target_guild_id)!
	} else {
		bl.remove(target_guild_id)!
	}
}

// Check if a guild is blacklisted
pub fn (this GuildBlacklistRepo) is_blacklisted(target_guild_id string) !bool {
	mut rows := sql this.conn {
		select from GuildBlacklist where guild_id == target_guild_id limit 1
	}!
	found := rows.len > 0
	for mut row in rows {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(rows) }
	return found
}

// free releases heap-allocated strings owned by GuildBlacklist.
@[unsafe]
pub fn (mut g GuildBlacklist) free() {
	unsafe { g.guild_id.free() }
}
