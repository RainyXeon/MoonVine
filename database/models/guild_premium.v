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

pub struct GuildPremiumRepo {
	Repo[GuildPremium]
}

pub fn new_guild_premium_model(conn orm.Connection) GuildPremiumRepo {
	return GuildPremiumRepo{
		Repo: Repo[GuildPremium]{conn}
	}
}

// Insert or update a guild's GuildPremium
pub fn (this GuildPremiumRepo) set(data GuildPremium) ! {
	existing := sql this.conn {
		select from GuildPremium where guild_id == data.guild_id limit 1
	}!

	if existing.len > 0 {
		sql this.conn {
			update GuildPremium set
				name = data.name,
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
