module models

import orm

@[table: 'guild_premium']
pub struct GuildPremium {
pub mut:
	guild_id    string @[primary]
	name        string @[attribute]
	redeemed_at i64    @[attribute]
	expires_at  i64    @[attribute] // Store Unix timestamp in ms/s, or -1 for 'lifetime'
	plan        string @[attribute]
}

// Create the table
pub fn (_ GuildPremium) create_table(conn orm.Connection) ! {
	sql conn {
		create table GuildPremium
	}!
}

// Drop the table
pub fn (_ GuildPremium) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table GuildPremium
	}!
}

// Insert or update a guild's GuildPremium
pub fn (_ GuildPremium) set(conn orm.Connection, data GuildPremium) ! {
	existing := sql conn {
		select from GuildPremium where guild_id == data.guild_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update GuildPremium set
				name = data.name,
				redeemed_at = data.redeemed_at,
				expires_at = data.expires_at,
				plan = data.plan
			where guild_id == data.guild_id
		}!
	} else {
		sql conn {
			insert data into GuildPremium
		}!
	}
}

// Get a single GuildPremium by guild_id
pub fn (_ GuildPremium) get(conn orm.Connection, target_guild_id string) !GuildPremium {
	rows := sql conn {
		select from GuildPremium where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('GuildPremium not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all GuildPremiums
pub fn (_ GuildPremium) all(conn orm.Connection) ![]GuildPremium {
	return sql conn {
		select from GuildPremium
	}!
}

// Delete a single guild's GuildPremium
pub fn (_ GuildPremium) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from GuildPremium where guild_id == target_guild_id
	}!
}

// Delete all rows in the GuildPremium table
pub fn (_ GuildPremium) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from GuildPremium where guild_id != ''
	}!
}

// Helper to check if the guild premium never expires
pub fn (gp GuildPremium) is_lifetime() bool {
	return gp.expires_at < 0
}
