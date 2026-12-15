module models

import orm

@[table: 'interactive_music']
pub struct InteractiveMusic {
pub mut:
	guild_id   string @[primary; sql_type: 'VARCHAR(191)']
	enable     bool   @[attribute]
	channel_id string @[attribute; sql_type: 'VARCHAR(191)']
	playmsg    string @[attribute]
	voice_id   string @[attribute; sql_type: 'VARCHAR(191)']
	category   string @[attribute]
}

pub struct InteractiveMusicRepo {
	Repo[InteractiveMusic]
}

pub fn new_interactive_music_model(conn orm.Connection) InteractiveMusicRepo {
	return InteractiveMusicRepo{
		Repo: Repo[InteractiveMusic]{conn}
	}
}

pub fn (this InteractiveMusicRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this InteractiveMusicRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_interactive_music_channel_id'
			table:   'interactive_music'
			columns: ['channel_id']
		},
		IndexDefinition{
			name:    'idx_interactive_music_voice_id'
			table:   'interactive_music'
			columns: ['voice_id']
		},
		IndexDefinition{
			name:    'idx_interactive_music_enable'
			table:   'interactive_music'
			columns: ['enable']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a guild's Setup
pub fn (this InteractiveMusicRepo) set(data InteractiveMusic) ! {
	mut existing := sql this.conn {
		select from InteractiveMusic where guild_id == data.guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update InteractiveMusic set
				enable = data.enable,
				channel_id = data.channel_id,
				playmsg = data.playmsg,
				voice_id = data.voice_id,
				category = data.category
			where guild_id == data.guild_id
		}!
	} else {
		sql this.conn {
			insert data into InteractiveMusic
		}!
	}
}

// free releases heap-allocated strings owned by InteractiveMusic.
@[unsafe]
pub fn (mut im InteractiveMusic) free() {
	unsafe {
		im.guild_id.free()
		im.channel_id.free()
		im.playmsg.free()
		im.voice_id.free()
		im.category.free()
	}
}
