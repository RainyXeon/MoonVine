module models

import orm
import json2

@[table: 'autoreconnect']
pub struct AutoReconnect {
pub mut:
	guild_id        string @[primary; sql_type: 'VARCHAR(191)']
	prefix          string @[attribute]
	text_id         string @[attribute; sql_type: 'VARCHAR(191)']
	voice_id        string @[attribute; sql_type: 'VARCHAR(191)']
	current         string @[attribute]
	config_loop     string @[attribute]
	config_volume   int    @[attribute]
	queue           string @[attribute] // This is json text array
	previous        string @[attribute] // This is json text array
	twentyfourseven bool   @[attribute]
}

pub struct AutoReconnectRepo {
	Repo[AutoReconnect]
}

pub fn new_autoreconnect_model(conn orm.Connection) AutoReconnectRepo {
	return AutoReconnectRepo{
		Repo: Repo[AutoReconnect]{conn}
	}
}

pub fn (this AutoReconnectRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this AutoReconnectRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_autoreconnect_twentyfourseven'
			table:   'autoreconnect'
			columns: ['twentyfourseven']
		},
		IndexDefinition{
			name:    'idx_autoreconnect_voice_id'
			table:   'autoreconnect'
			columns: ['voice_id']
		},
		IndexDefinition{
			name:    'idx_autoreconnect_text_id'
			table:   'autoreconnect'
			columns: ['text_id']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a guild's AutoReconnect
pub fn (this AutoReconnectRepo) set(data AutoReconnect) ! {
	mut existing := sql this.conn {
		select from AutoReconnect where guild_id == data.guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update AutoReconnect set
				prefix = data.prefix,
				text_id = data.text_id,
				voice_id = data.voice_id,
				current = data.current,
				config_loop = data.config_loop,
				config_volume = data.config_volume,
				queue = data.queue,
				previous = data.previous,
				twentyfourseven = data.twentyfourseven
			where guild_id == data.guild_id
		}!
	} else {
		sql this.conn {
			insert data into AutoReconnect
		}!
	}
}

pub fn (a AutoReconnect) get_queue() []string {
	return json2.decode[[]string](a.queue) or { []string{} }
}

pub fn (mut a AutoReconnect) set_queue(tracks []string) {
	unsafe { a.queue.free() }
	a.queue = json2.encode(tracks)
}

pub fn (a AutoReconnect) get_previous() []string {
	return json2.decode[[]string](a.previous) or { []string{} }
}

pub fn (mut a AutoReconnect) set_previous(tracks []string) {
	unsafe { a.previous.free() }
	a.previous = json2.encode(tracks)
}

// free releases heap-allocated strings owned by AutoReconnect.
@[unsafe]
pub fn (mut a AutoReconnect) free() {
	unsafe {
		a.guild_id.free()
		a.prefix.free()
		a.text_id.free()
		a.voice_id.free()
		a.current.free()
		a.config_loop.free()
		a.queue.free()
		a.previous.free()
	}
}
