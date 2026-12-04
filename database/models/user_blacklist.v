module models

import orm

@[table: 'user_blacklist']
pub struct UserBlacklist {
pub mut:
	id string @[primary; sql_type: 'VARCHAR(191)']
}

pub struct UserBlacklistRepo {
	Repo[UserBlacklist]
}

pub fn new_user_blacklist_model(conn orm.Connection) UserBlacklistRepo {
	return UserBlacklistRepo{
		Repo: Repo[UserBlacklist]{conn}
	}
}

// Add a guild to the blacklist (inserts row if not already present)
pub fn (this UserBlacklistRepo) add(user_id string) ! {
	existing := sql this.conn {
		select from UserBlacklist where id == user_id limit 1
	}!

	if existing.len == 0 {
		data := UserBlacklist{
			id: user_id
		}
		sql this.conn {
			insert data into UserBlacklist
		}!
	}
}

// Remove a guild from the blacklist
pub fn (this UserBlacklistRepo) remove(user_id string) ! {
	sql this.conn {
		delete from UserBlacklist where id == user_id
	}!
}

// Convenience toggle/setter matching your other models' `set` API
pub fn (bl UserBlacklistRepo) set(user_id string, is_blacklisted bool) ! {
	if is_blacklisted {
		bl.add(user_id)!
	} else {
		bl.remove(user_id)!
	}
}

// Check if a guild is blacklisted
pub fn (this UserBlacklistRepo) is_blacklisted(user_id string) !bool {
	rows := sql this.conn {
		select from UserBlacklist where id == user_id limit 1
	}!
	return rows.len > 0
}
