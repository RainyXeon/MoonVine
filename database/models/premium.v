module models

import orm

@[table: 'premium']
pub struct Premium {
pub mut:
	user_id     string @[primary; sql_type: 'VARCHAR(191)']
	username    string @[attribute]
	redeemed_at i64    @[attribute]
	expires_at  i64    @[attribute] // Store Unix timestamp in ms/s, or -1 for 'lifetime'
	plan        string @[attribute; sql_type: 'VARCHAR(191)']
}

pub struct PremiumRepo {
	Repo[Premium]
}

pub fn new_premium_model(conn orm.Connection) PremiumRepo {
	return PremiumRepo{
		Repo: Repo[Premium]{conn}
	}
}

pub fn (this PremiumRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this PremiumRepo) create_indexes() ! {
	this.ensure_indexes([
		IndexDefinition{
			name:    'idx_premium_expires_at'
			table:   'premium'
			columns: ['expires_at']
		},
		IndexDefinition{
			name:    'idx_premium_plan'
			table:   'premium'
			columns: ['plan']
		},
	])!
}

// Insert or update a user's Premium
pub fn (this PremiumRepo) set(data Premium) ! {
	existing := sql this.conn {
		select from Premium where user_id == data.user_id limit 1
	}!

	if existing.len > 0 {
		sql this.conn {
			update Premium set
				username = data.username,
				redeemed_at = data.redeemed_at,
				expires_at = data.expires_at,
				plan = data.plan
			where user_id == data.user_id
		}!
	} else {
		sql this.conn {
			insert data into Premium
		}!
	}
}

// Get a single Premium by user_id
pub fn (this PremiumRepo) get(target_user_id string) !Premium {
	rows := sql this.conn {
		select from Premium where user_id == target_user_id limit 1
	}!
	if rows.len == 0 {
		return error('Premium not found for user ${target_user_id}')
	}
	return rows[0]
}

// Delete a single user's Premium
pub fn (this PremiumRepo) delete(target_user_id string) ! {
	sql this.conn {
		delete from Premium where user_id == target_user_id
	}!
}

// Delete all rows in the Premium table
pub fn (this PremiumRepo) delete_all() ! {
	sql this.conn {
		delete from Premium where user_id != ''
	}!
}

// Helper to check if the user premium never expires
pub fn (p Premium) is_lifetime() bool {
	return p.expires_at < 0
}
