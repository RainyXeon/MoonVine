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
	id          string @[primary; sql_type: 'VARCHAR(191)']
	name        string @[attribute; sql_type: 'VARCHAR(191)']
	owner       string @[attribute; sql_type: 'VARCHAR(191)']
	tracks      string @[attribute] // JSON encoded []PlaylistTrack
	is_private  bool   @[attribute] // Renamed from `private` (reserved keyword in V)
	created     i64    @[attribute]
	description string @[attribute]
}

pub struct PlaylistRepo {
	Repo[Playlist]
}

pub fn new_playlist_model(conn orm.Connection) PlaylistRepo {
	return PlaylistRepo{
		Repo: Repo[Playlist]{conn}
	}
}

pub fn (this PlaylistRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this PlaylistRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_playlist_owner'
			table:   'playlist'
			columns: ['owner']
		},
		IndexDefinition{
			name:    'idx_playlist_name'
			table:   'playlist'
			columns: ['name']
		},
		IndexDefinition{
			name:    'idx_playlist_is_private_created'
			table:   'playlist'
			columns: ['is_private', 'created']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a Playlist
pub fn (this PlaylistRepo) set(data Playlist) ! {
	mut existing := sql this.conn {
		select from Playlist where id == data.id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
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
		sql this.conn {
			insert data into Playlist
		}!
	}
}

// Get a single Playlist by id
pub fn (this PlaylistRepo) get(target_id string) !Playlist {
	rows := sql this.conn {
		select from Playlist where id == target_id limit 1
	}!
	if rows.len == 0 {
		unsafe { free_rows_buffer(rows) }
		return error('Playlist not found: ${target_id}')
	}
	res := rows[0]
	unsafe { free_rows_buffer(rows) }
	return res
}

// Get all Playlists owned by a specific user
pub fn (this PlaylistRepo) get_by_owner(target_owner string) ![]Playlist {
	return sql this.conn {
		select from Playlist where owner == target_owner
	}!
}

// Delete a single Playlist
pub fn (this PlaylistRepo) delete(target_id string) ! {
	sql this.conn {
		delete from Playlist where id == target_id
	}!
}

// Delete all rows in the Playlist table
pub fn (this PlaylistRepo) delete_all() ! {
	sql this.conn {
		delete from Playlist where id != ''
	}!
}

// JSON helpers for tracks
pub fn (p Playlist) get_tracks() []PlaylistTrack {
	return json2.decode[[]PlaylistTrack](p.tracks) or { []PlaylistTrack{} }
}

pub fn (mut p Playlist) set_tracks(track_list []PlaylistTrack) {
	unsafe { p.tracks.free() }
	p.tracks = json2.encode(track_list)
}

// free releases heap-allocated strings owned by PlaylistTrack.
@[unsafe]
pub fn (mut t PlaylistTrack) free() {
	unsafe {
		t.title.free()
		t.uri.free()
		t.thumbnail.free()
		t.author.free()
		t.requester.free()
	}
}

// free releases heap-allocated strings owned by Playlist.
@[unsafe]
pub fn (mut p Playlist) free() {
	unsafe {
		p.id.free()
		p.name.free()
		p.owner.free()
		p.tracks.free()
		p.description.free()
	}
}
