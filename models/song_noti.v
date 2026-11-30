module models

import orm

@[table: 'song_noti']
pub struct SongNoti {
pub mut:
	guild_id string @[primary]
}

// Create the table
pub fn (_ SongNoti) create_table(conn orm.Connection) ! {
	sql conn {
		create table SongNoti
	}!
}

// Drop the table
pub fn (_ SongNoti) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table SongNoti
	}!
}

// Enable song notifications for a guild (inserts row if not already present)
pub fn (_ SongNoti) enable(conn orm.Connection, target_guild_id string) ! {
	existing := sql conn {
		select from SongNoti where guild_id == target_guild_id limit 1
	}!

	if existing.len == 0 {
		data := SongNoti{
			guild_id: target_guild_id
		}
		sql conn {
			insert data into SongNoti
		}!
	}
}

// Disable song notifications for a guild (removes the row)
pub fn (_ SongNoti) disable(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from SongNoti where guild_id == target_guild_id
	}!
}

// Convenience toggle/setter matching your other models' `set` API
pub fn (sn SongNoti) set(conn orm.Connection, target_guild_id string, enabled bool) ! {
	if enabled {
		sn.enable(conn, target_guild_id)!
	} else {
		sn.disable(conn, target_guild_id)!
	}
}

// Check if song notifications are enabled for a guild
pub fn (_ SongNoti) is_enabled(conn orm.Connection, target_guild_id string) !bool {
	rows := sql conn {
		select from SongNoti where guild_id == target_guild_id limit 1
	}!
	return rows.len > 0
}

// Get a single SongNoti record by guild_id
pub fn (_ SongNoti) get(conn orm.Connection, target_guild_id string) !SongNoti {
	rows := sql conn {
		select from SongNoti where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('SongNoti not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all SongNoti records
pub fn (_ SongNoti) all(conn orm.Connection) ![]SongNoti {
	return sql conn {
		select from SongNoti
	}!
}

// Delete all rows in the SongNoti table
pub fn (_ SongNoti) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from SongNoti where guild_id != ''
	}!
}
