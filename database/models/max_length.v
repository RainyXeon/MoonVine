module models

import orm

@[table: 'max_length']
pub struct MaxLength {
pub mut:
	guild_id string @[primary; sql_type: 'VARCHAR(191)']
	length   int    @[attribute]
}

pub struct MaxLengthRepo {
	Repo[MaxLength]
}

pub fn new_max_length_model(conn orm.Connection) MaxLengthRepo {
	return MaxLengthRepo{
		Repo: Repo[MaxLength]{conn}
	}
}

// Insert or update a guild's max length
pub fn (this MaxLengthRepo) set(target_guild_id string, new_length int) ! {
	mut existing := sql this.conn {
		select from MaxLength where guild_id == target_guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update MaxLength set length = new_length where guild_id == target_guild_id
		}!
	} else {
		data := MaxLength{
			guild_id: target_guild_id
			length:   new_length
		}
		sql this.conn {
			insert data into MaxLength
		}!
	}
}

// free releases heap-allocated strings owned by MaxLength.
@[unsafe]
pub fn (mut m MaxLength) free() {
	unsafe { m.guild_id.free() }
}
