module models

import orm

@[table: 'code']
pub struct Code {
pub mut:
	code       string @[primary]
	plan       string @[attribute]
	expires_at i64    @[attribute] // Store Unix timestamp in ms/s, or -1 (or 0) for 'lifetime'
}

// Create the table
pub fn (_ Code) create_table(conn orm.Connection) ! {
	sql conn {
		create table Code
	}!
}

// Drop the table
pub fn (_ Code) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Code
	}!
}

// Insert or update a Code
pub fn (_ Code) set(conn orm.Connection, data Code) ! {
	existing := sql conn {
		select from Code where code == data.code limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update Code set
				plan = data.plan,
				expires_at = data.expires_at
			where code == data.code
		}!
	} else {
		sql conn {
			insert data into Code
		}!
	}
}

// Get a single Code by code
pub fn (_ Code) get(conn orm.Connection, target_code string) !Code {
	rows := sql conn {
		select from Code where code == target_code limit 1
	}!
	if rows.len == 0 {
		return error('Code not found: ${target_code}')
	}
	return rows[0]
}

// Get all Codes
pub fn (_ Code) all(conn orm.Connection) ![]Code {
	return sql conn {
		select from Code
	}!
}

// Delete a single Code
pub fn (_ Code) delete(conn orm.Connection, target_code string) ! {
	sql conn {
		delete from Code where code == target_code
	}!
}

// Delete all rows in the Code table
pub fn (_ Code) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Code where code != ''
	}!
}

// Helper to check if the code never expires
pub fn (c Code) is_lifetime() bool {
	return c.expires_at < 0
}
