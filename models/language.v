module models

import orm

@[table: 'language']
pub struct Language {
pub mut:
	guild_id string @[primary]
	language string @[attribute]
}

// Create the table
pub fn (_ Language) create_table(conn orm.Connection) ! {
	sql conn {
		create table Language
	}!
}

// Drop the table
pub fn (_ Language) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Language
	}!
}

// Insert or update a guild's language. Returns true when a new row was inserted.
pub fn (_ Language) set(conn orm.Connection, target_guild_id string, new_language string) !bool {
	existing := sql conn {
		select from Language where guild_id == target_guild_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update Language set language = new_language where guild_id == target_guild_id
		}!
		return false
	}
	data := Language{
		guild_id: target_guild_id
		language: new_language
	}
	sql conn {
		insert data into Language
	}!
	return true
}

// Get a single Language by guild_id
pub fn (_ Language) get(conn orm.Connection, target_guild_id string) !Language {
	rows := sql conn {
		select from Language where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('Language not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all Languages
pub fn (_ Language) all(conn orm.Connection) ![]Language {
	return sql conn {
		select from Language
	}!
}

// Delete a single guild's Language
pub fn (_ Language) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from Language where guild_id == target_guild_id
	}!
}

// Delete all rows in the Language table
pub fn (_ Language) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Language where guild_id != ''
	}!
}
