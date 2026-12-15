module models

import orm

@[table: 'guild_premium']
pub struct GuildPremium {
pub mut:
	guild_id    string @[primary; sql_type: 'VARCHAR(191)']
	redeemed_at i64    @[attribute]
	expires_at  i64    @[attribute] // Store Unix timestamp in ms/s, or -1 for 'lifetime'
	plan        string @[attribute; sql_type: 'VARCHAR(191)']
}

pub struct GuildPremiumRepo {
	Repo[GuildPremium]
}

pub fn new_guild_premium_model(conn orm.Connection) GuildPremiumRepo {
	return GuildPremiumRepo{
		Repo: Repo[GuildPremium]{conn}
	}
}

pub fn (this GuildPremiumRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this GuildPremiumRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_guild_premium_expires_at'
			table:   'guild_premium'
			columns: ['expires_at']
		},
		IndexDefinition{
			name:    'idx_guild_premium_plan'
			table:   'guild_premium'
			columns: ['plan']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a guild's GuildPremium
pub fn (this GuildPremiumRepo) set(data GuildPremium) ! {
	mut existing := sql this.conn {
		select from GuildPremium where guild_id == data.guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update GuildPremium set
				redeemed_at = data.redeemed_at,
				expires_at = data.expires_at,
				plan = data.plan
			where guild_id == data.guild_id
		}!
	} else {
		sql this.conn {
			insert data into GuildPremium
		}!
	}
}

// Helper to check if the guild premium never expires
pub fn (gp GuildPremium) is_lifetime() bool {
	return gp.expires_at < 0
}

// Add to GuildPremiumRepo in models
pub fn (this GuildPremiumRepo) delete_expired(now i64) ! {
	sql this.conn {
		delete from GuildPremium where expires_at >= 0 && expires_at <= now
	}!
}

// free releases heap-allocated strings owned by GuildPremium.
@[unsafe]
pub fn (mut gp GuildPremium) free() {
	unsafe {
		gp.guild_id.free()
		gp.plan.free()
	}
}
