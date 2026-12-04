module models

import orm

@[table: 'blacklist']
pub struct Blacklist {
pub mut:
	guild_id string @[primary; sql_type: 'VARCHAR(191)']
}

pub struct BlacklistRepo {
	Repo[Blacklist]
}

pub fn new_blacklist_model(conn orm.Connection) BlacklistRepo {
	return BlacklistRepo{
		Repo: Repo[Blacklist]{conn}
	}
}

// Add a guild to the blacklist (inserts row if not already present)
pub fn (this BlacklistRepo) add(target_guild_id string) ! {
	existing := sql this.conn {
		select from Blacklist where guild_id == target_guild_id limit 1
	}!

	if existing.len == 0 {
		data := Blacklist{
			guild_id: target_guild_id
		}
		sql this.conn {
			insert data into Blacklist
		}!
	}
}

// Remove a guild from the blacklist
pub fn (this BlacklistRepo) remove(target_guild_id string) ! {
	sql this.conn {
		delete from Blacklist where guild_id == target_guild_id
	}!
}

// Convenience toggle/setter matching your other models' `set` API
pub fn (bl BlacklistRepo) set(target_guild_id string, is_blacklisted bool) ! {
	if is_blacklisted {
		bl.add(target_guild_id)!
	} else {
		bl.remove(target_guild_id)!
	}
}

// Check if a guild is blacklisted
pub fn (this BlacklistRepo) is_blacklisted(target_guild_id string) !bool {
	rows := sql this.conn {
		select from Blacklist where guild_id == target_guild_id limit 1
	}!
	return rows.len > 0
}
