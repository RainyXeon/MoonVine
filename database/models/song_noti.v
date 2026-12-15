module models

import orm

@[table: 'song_noti']
pub struct SongNoti {
pub mut:
	guild_id string @[primary; sql_type: 'VARCHAR(191)']
}

pub struct SongNotiRepo {
	Repo[SongNoti]
}

pub fn new_song_noti_model(conn orm.Connection) SongNotiRepo {
	return SongNotiRepo{
		Repo: Repo[SongNoti]{conn}
	}
}

// Enable song notifications for a guild (inserts row if not already present)
pub fn (this SongNotiRepo) enable(target_guild_id string) ! {
	mut existing := sql this.conn {
		select from SongNoti where guild_id == target_guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if !has_existing {
		data := SongNoti{
			guild_id: target_guild_id
		}
		sql this.conn {
			insert data into SongNoti
		}!
	}
}

// Disable song notifications for a guild (removes the row)
pub fn (this SongNotiRepo) disable(target_guild_id string) ! {
	sql this.conn {
		delete from SongNoti where guild_id == target_guild_id
	}!
}

// Convenience toggle/setter matching your other models' `set` API
pub fn (sn SongNotiRepo) set(target_guild_id string, enabled bool) ! {
	if enabled {
		sn.enable(target_guild_id)!
	} else {
		sn.disable(target_guild_id)!
	}
}

// Check if song notifications are enabled for a guild
pub fn (this SongNotiRepo) is_enabled(target_guild_id string) !bool {
	mut rows := sql this.conn {
		select from SongNoti where guild_id == target_guild_id limit 1
	}!
	found := rows.len > 0
	for mut row in rows {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(rows) }
	return found
}

// free releases heap-allocated strings owned by SongNoti.
@[unsafe]
pub fn (mut s SongNoti) free() {
	unsafe { s.guild_id.free() }
}
