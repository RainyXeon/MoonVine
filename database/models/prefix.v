module models

import orm

@[table: 'prefix']
pub struct Prefix {
pub mut:
	guild_id string @[primary; sql_type: 'VARCHAR(191)']
	prefix   string @[attribute]
}

pub struct PrefixRepo {
	Repo[Prefix]
}

pub fn new_prefix_model(conn orm.Connection) PrefixRepo {
	return PrefixRepo{
		Repo: Repo[Prefix]{conn}
	}
}

// Insert or update a guild's prefix. Returns true when a new row was inserted.
pub fn (this PrefixRepo) set(target_guild_id string, new_prefix string) !bool {
	mut existing := sql this.conn {
		select from Prefix where guild_id == target_guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update Prefix set prefix = new_prefix where guild_id == target_guild_id
		}!
		return false
	}
	data := Prefix{
		guild_id: target_guild_id
		prefix:   new_prefix
	}
	sql this.conn {
		insert data into Prefix
	}!
	return true
}

// free releases heap-allocated strings owned by Prefix.
@[unsafe]
pub fn (mut p Prefix) free() {
	unsafe {
		p.guild_id.free()
		p.prefix.free()
	}
}
