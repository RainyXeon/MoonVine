module models

import orm

@[table: 'prefix']
pub struct Prefix {
pub mut:
	guild_id string @[primary]
	prefix   string @[attribute]
}

// Create the table
pub fn (_ Prefix) create_table(conn orm.Connection) ! {
	sql conn {
		create table Prefix
	}!
}

// Drop the table
pub fn (_ Prefix) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Prefix
	}!
}

// Insert or update a guild's prefix
pub fn (_ Prefix) set(conn orm.Connection, target_guild_id string, new_prefix string) ! {
	existing := sql conn {
		select from Prefix where guild_id == target_guild_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update Prefix set prefix = new_prefix where guild_id == target_guild_id
		}!
	} else {
		data := Prefix{
			guild_id: target_guild_id
			prefix:   new_prefix
		}
		sql conn {
			insert data into Prefix
		}!
	}
}

// Get a single prefix by guild_id
pub fn (_ Prefix) get(conn orm.Connection, target_guild_id string) !Prefix {
	rows := sql conn {
		select from Prefix where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('prefix not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all prefixes
pub fn (_ Prefix) all(conn orm.Connection) ![]Prefix {
	return sql conn {
		select from Prefix
	}!
}

// Delete a single guild's prefix
pub fn (_ Prefix) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from Prefix where guild_id == target_guild_id
	}!
}

// Delete all rows in the prefix table
pub fn (_ Prefix) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Prefix where guild_id != ''
	}!
}
