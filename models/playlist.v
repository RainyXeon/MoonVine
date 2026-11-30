module models

import orm
import json2

pub struct PlaylistTrack {
pub mut:
	title     string
	uri       string
	length    i64
	thumbnail string
	author    string
	requester string // Store user ID (or JSON string if requester can be an object)
}

@[table: 'playlist']
pub struct Playlist {
pub mut:
	id          string @[primary]
	name        string @[attribute]
	owner       string @[attribute]
	tracks      string @[attribute] // JSON encoded []PlaylistTrack
	is_private  bool   @[attribute] // Renamed from `private` (reserved keyword in V)
	created     i64    @[attribute]
	description string @[attribute]
}

// Create the table
pub fn (_ Playlist) create_table(conn orm.Connection) ! {
	sql conn {
		create table Playlist
	}!
}

// Drop the table
pub fn (_ Playlist) drop_table(conn orm.Connection) ! {
	sql conn {
		drop table Playlist
	}!
}

// Insert or update a Playlist
pub fn (_ Playlist) set(conn orm.Connection, data Playlist) ! {
	existing := sql conn {
		select from Playlist where id == data.id limit 1
	}!

	if existing.len > 0 {
		sql conn {
			update Playlist set
				name = data.name,
				owner = data.owner,
				tracks = data.tracks,
				is_private = data.is_private,
				created = data.created,
				description = data.description
			where id == data.id
		}!
	} else {
		sql conn {
			insert data into Playlist
		}!
	}
}

// Get a single Playlist by id
pub fn (_ Playlist) get(conn orm.Connection, target_id string) !Playlist {
	rows := sql conn {
		select from Playlist where id == target_id limit 1
	}!
	if rows.len == 0 {
		return error('Playlist not found: ${target_id}')
	}
	return rows[0]
}

// Get all Playlists owned by a specific user
pub fn (_ Playlist) get_by_owner(conn orm.Connection, target_owner string) ![]Playlist {
	return sql conn {
		select from Playlist where owner == target_owner
	}!
}

// Get all Playlists
pub fn (_ Playlist) all(conn orm.Connection) ![]Playlist {
	return sql conn {
		select from Playlist
	}!
}

// Delete a single Playlist
pub fn (_ Playlist) delete(conn orm.Connection, target_id string) ! {
	sql conn {
		delete from Playlist where id == target_id
	}!
}

// Delete all rows in the Playlist table
pub fn (_ Playlist) delete_all(conn orm.Connection) ! {
	sql conn {
		delete from Playlist where id != ''
	}!
}

// JSON helpers for tracks
pub fn (p Playlist) get_tracks() []PlaylistTrack {
	return json2.decode[[]PlaylistTrack](p.tracks) or { []PlaylistTrack{} }
}

pub fn (mut p Playlist) set_tracks(track_list []PlaylistTrack) {
	p.tracks = json2.encode(track_list)
}
