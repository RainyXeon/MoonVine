module models

import orm

@[table: 'max_length']
pub struct MaxLength {
pub mut:
	guild_id string @[primary]
	length   int    @[attribute]
}

// Create the table
pub fn (_ MaxLength) create_table(conn orm.Connection) ! {
	sql conn {
		create table MaxLength
	}!
}

// Drop the table
pub fn (_ MaxLength) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table MaxLength
	}!
}

// Insert or update a guild's max length
pub fn (_ MaxLength) set(conn orm.Connection, target_guild_id string, new_length int) ! {
	existing := sql conn {
		select from MaxLength where guild_id == target_guild_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update MaxLength set length = new_length where guild_id == target_guild_id
		}!
	} else {
		data := MaxLength{
			guild_id: target_guild_id
			length:   new_length
		}
		sql conn {
			insert data into MaxLength
		}!
	}
}

// Get a single MaxLength by guild_id
pub fn (_ MaxLength) get(conn orm.Connection, target_guild_id string) !MaxLength {
	rows := sql conn {
		select from MaxLength where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('MaxLength not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all MaxLengths
pub fn (_ MaxLength) all(conn orm.Connection) ![]MaxLength {
	return sql conn {
		select from MaxLength
	}!
}

// Delete a single guild's MaxLength
pub fn (_ MaxLength) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from MaxLength where guild_id == target_guild_id
	}!
}

// Delete all rows in the MaxLength table
pub fn (_ MaxLength) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from MaxLength where guild_id != ''
	}!
}
