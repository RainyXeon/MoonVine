module models

import orm

@[table: 'blacklist']
pub struct Blacklist {
pub mut:
	guild_id string @[primary]
}

// Create the table
pub fn (_ Blacklist) create_table(conn orm.Connection) ! {
	sql conn {
		create table Blacklist
	}!
}

// Drop the table
pub fn (_ Blacklist) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Blacklist
	}!
}

// Add a guild to the blacklist (inserts row if not already present)
pub fn (_ Blacklist) add(conn orm.Connection, target_guild_id string) ! {
	existing := sql conn {
		select from Blacklist where guild_id == target_guild_id limit 1
	}!

	if existing.len == 0 {
		data := Blacklist{
			guild_id: target_guild_id
		}
		sql conn {
			insert data into Blacklist
		}!
	}
}

// Remove a guild from the blacklist
pub fn (_ Blacklist) remove(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from Blacklist where guild_id == target_guild_id
	}!
}

// Convenience toggle/setter matching your other models' `set` API
pub fn (bl Blacklist) set(conn orm.Connection, target_guild_id string, is_blacklisted bool) ! {
	if is_blacklisted {
		bl.add(conn, target_guild_id)!
	} else {
		bl.remove(conn, target_guild_id)!
	}
}

// Check if a guild is blacklisted
pub fn (_ Blacklist) is_blacklisted(conn orm.Connection, target_guild_id string) !bool {
	rows := sql conn {
		select from Blacklist where guild_id == target_guild_id limit 1
	}!
	return rows.len > 0
}

// Get a single Blacklist record by guild_id
pub fn (_ Blacklist) get(conn orm.Connection, target_guild_id string) !Blacklist {
	rows := sql conn {
		select from Blacklist where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('Blacklist not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all Blacklist records
pub fn (_ Blacklist) all(conn orm.Connection) ![]Blacklist {
	return sql conn {
		select from Blacklist
	}!
}

// Delete a single guild's Blacklist
pub fn (_ Blacklist) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from Blacklist where guild_id == target_guild_id
	}!
}

// Delete all rows in the Blacklist table
pub fn (_ Blacklist) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Blacklist where guild_id != ''
	}!
}
