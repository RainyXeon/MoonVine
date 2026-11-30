module models

import orm
import json2

@[table: 'autoreconnect']
pub struct AutoReconnect {
pub mut:
	guild_id        string @[primary]
	prefix          string @[attribute]
	text_id         string @[attribute]
	voice_id        string @[attribute]
	current         string @[attribute]
	config_loop     string @[attribute]
	config_volume   int    @[attribute]
	queue           string @[attribute] // This is json text array
	previous        string @[attribute] // This is json text array
	twentyfourseven bool   @[attribute]
}

// Create the table
pub fn (_ AutoReconnect) create_table(conn orm.Connection) ! {
	sql conn {
		create table AutoReconnect
	}!
}

// Drop the table
pub fn (_ AutoReconnect) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table AutoReconnect
	}!
}

// Insert or update a guild's AutoReconnect
pub fn (_ AutoReconnect) set(conn orm.Connection, data AutoReconnect) ! {
	existing := sql conn {
		select from AutoReconnect where guild_id == data.guild_id limit 1
	}!

	if existing.len > 0 {
		sql conn {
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
		sql conn {
			insert data into AutoReconnect
		}!
	}
}

// Get a single AutoReconnect by guild_id
pub fn (_ AutoReconnect) get(conn orm.Connection, target_guild_id string) !AutoReconnect {
	rows := sql conn {
		select from AutoReconnect where guild_id == target_guild_id limit 1
	}!
	if rows.len == 0 {
		return error('AutoReconnect not found for guild ${target_guild_id}')
	}
	return rows[0]
}

// Get all AutoReconnects
pub fn (_ AutoReconnect) all(conn orm.Connection) ![]AutoReconnect {
	return sql conn {
		select from AutoReconnect
	}!
}

// Delete a single guild's AutoReconnect
pub fn (_ AutoReconnect) delete(conn orm.Connection, target_guild_id string) ! {
	sql conn {
		delete from AutoReconnect where guild_id == target_guild_id
	}!
}

// Delete all rows in the AutoReconnect table
pub fn (_ AutoReconnect) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from AutoReconnect where guild_id != ''
	}!
}

pub fn (a AutoReconnect) get_queue() []string {
	return json2.decode[[]string](a.queue) or { []string{} }
}

pub fn (mut a AutoReconnect) set_queue(tracks []string) {
	a.queue = json2.encode(tracks)
}

pub fn (a AutoReconnect) get_previous() []string {
	return json2.decode[[]string](a.previous) or { []string{} }
}

pub fn (mut a AutoReconnect) set_previous(tracks []string) {
	a.previous = json2.encode(tracks)
}
