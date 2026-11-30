module models

import orm

@[table: 'setup']
pub struct Setup {
pub mut:
	guild_id   string @[primary]
	enable     bool   @[attribute]
	channel_id string @[attribute]
	playmsg    string @[attribute]
	voice_id   string @[attribute]
	category   string @[attribute]
}

// Create the table
pub fn (_ Setup) create_table(conn orm.Connection) ! {
	sql conn {
		create table Setup
	}!
}

// Drop the table
pub fn (_ Setup) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Setup
	}!
}

// Insert or update a guild's Setup
pub fn (_ Setup) set(conn orm.Connection, data Setup) ! {
	existing := sql conn {
		select from Setup where guild_id == data.guild_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update Setup set
				enable = data.enable,
				channel_id = data.channel_id,
				playmsg = data.playmsg,
				voice_id = data.voice_id,
				category = data.category
			where guild_id == data.guild_id
		}!
	} else {
		sql conn {
			insert data into Setup
		}!
	}
}

// Get a single Setup by guild_id
pub fn (_ Setup) get(conn orm.Connection, target_guild_id string) !Setup {
	rows := sql conn {
		select from Setup where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('Setup not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all Setups
pub fn (_ Setup) all(conn orm.Connection) ![]Setup {
	return sql conn {
		select from Setup
	}!
}

// Delete a single guild's Setup
pub fn (_ Setup) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from Setup where guild_id == target_guild_id
	}!
}

// Delete all rows in the Setup table
pub fn (_ Setup) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Setup where guild_id != ''
	}!
}
