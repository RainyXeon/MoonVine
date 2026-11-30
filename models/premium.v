module models

import orm

@[table: 'premium']
pub struct Premium {
pub mut:
	user_id     string @[primary]
	username    string @[attribute]
	redeemed_at i64    @[attribute]
	expires_at  i64    @[attribute] // Store Unix timestamp in ms/s, or -1 for 'lifetime'
	plan        string @[attribute]
}

// Create the table
pub fn (_ Premium) create_table(conn orm.Connection) ! {
	sql conn {
		create table Premium
	}!
}

// Drop the table
pub fn (_ Premium) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Premium
	}!
}

// Insert or update a user's Premium
pub fn (_ Premium) set(conn orm.Connection, data Premium) ! {
	existing := sql conn {
		select from Premium where user_id == data.user_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update Premium set
				username = data.username,
				redeemed_at = data.redeemed_at,
				expires_at = data.expires_at,
				plan = data.plan
			where user_id == data.user_id
		}!
	} else {
		sql conn {
			insert data into Premium
		}!
	}
}

// Get a single Premium by user_id
pub fn (_ Premium) get(conn orm.Connection, target_user_id string) !Premium {
	rows := sql conn {
		select from Premium where user_id == target_user_id limit 1
	}!
	if rows.len == 0 {
		return error('Premium not found for user ${target_user_id}')
	}
	return rows[0]
}

// Get all Premiums
pub fn (_ Premium) all(conn orm.Connection) ![]Premium {
	return sql conn {
		select from Premium
	}!
}

// Delete a single user's Premium
pub fn (_ Premium) delete(conn orm.Connection, target_user_id string) ! {
	sql conn {
		delete from Premium where user_id == target_user_id
	}!
}

// Delete all rows in the Premium table
pub fn (_ Premium) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Premium where user_id != ''
	}!
}

// Helper to check if the user premium never expires
pub fn (p Premium) is_lifetime() bool {
	return p.expires_at < 0
}
