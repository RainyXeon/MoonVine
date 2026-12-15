module models

import orm

@[table: 'user_premium']
pub struct UserPremium {
pub mut:
	user_id     string @[primary; sql_type: 'VARCHAR(191)']
	redeemed_at i64    @[attribute]
	expires_at  i64    @[attribute] // Store Unix timestamp in ms/s, or -1 for 'lifetime'
	plan        string @[attribute; sql_type: 'VARCHAR(191)']
}

pub struct UserPremiumRepo {
	Repo[UserPremium]
}

pub fn new_user_premium_model(conn orm.Connection) UserPremiumRepo {
	return UserPremiumRepo{
		Repo: Repo[UserPremium]{conn}
	}
}

pub fn (this UserPremiumRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this UserPremiumRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_user_premium_expires_at'
			table:   'user_premium'
			columns: ['expires_at']
		},
		IndexDefinition{
			name:    'idx_user_premium_plan'
			table:   'user_premium'
			columns: ['plan']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a user's Premium
pub fn (this UserPremiumRepo) set(data UserPremium) ! {
	mut existing := sql this.conn {
		select from UserPremium where user_id == data.user_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update UserPremium set
				redeemed_at = data.redeemed_at,
				expires_at = data.expires_at,
				plan = data.plan
			where user_id == data.user_id
		}!
	} else {
		sql this.conn {
			insert data into UserPremium
		}!
	}
}

// Get a single Premium by user_id
pub fn (this UserPremiumRepo) get(target_user_id string) !UserPremium {
	rows := sql this.conn {
		select from UserPremium where user_id == target_user_id limit 1
	}!
	if rows.len == 0 {
		unsafe { free_rows_buffer(rows) }
		return error('UserPremium not found for user ${target_user_id}')
	}
	res := rows[0]
	unsafe { free_rows_buffer(rows) }
	return res
}

// Delete a single user's Premium
pub fn (this UserPremiumRepo) delete(target_user_id string) ! {
	sql this.conn {
		delete from UserPremium where user_id == target_user_id
	}!
}

// Delete all rows in the Premium table
pub fn (this UserPremiumRepo) delete_all() ! {
	sql this.conn {
		delete from UserPremium where user_id != ''
	}!
}

// Helper to check if the user premium never expires
pub fn (p UserPremium) is_lifetime() bool {
	return p.expires_at < 0
}

// Add to UserPremiumRepo in models
pub fn (this UserPremiumRepo) delete_expired(now i64) ! {
	sql this.conn {
		delete from UserPremium where expires_at >= 0 && expires_at <= now
	}!
}

// free releases heap-allocated strings owned by UserPremium.
@[unsafe]
pub fn (mut p UserPremium) free() {
	unsafe {
		p.user_id.free()
		p.plan.free()
	}
}
