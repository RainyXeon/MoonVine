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

pub struct AutoReconnectRepo {
	Repo[AutoReconnect]
}

pub fn new_autoreconnect_model(conn orm.Connection) AutoReconnectRepo {
	return AutoReconnectRepo{
		Repo: Repo[AutoReconnect]{conn}
	}
}

// Insert or update a guild's AutoReconnect
pub fn (this AutoReconnectRepo) set(data AutoReconnect) ! {
	existing := sql this.conn {
		select from AutoReconnect where guild_id == data.guild_id limit 1
	}!

	if existing.len > 0 {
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
	a.queue = json2.encode(tracks)
}

pub fn (a AutoReconnect) get_previous() []string {
	return json2.decode[[]string](a.previous) or { []string{} }
}

pub fn (mut a AutoReconnect) set_previous(tracks []string) {
	a.previous = json2.encode(tracks)
}
