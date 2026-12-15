module models

import orm

@[table: 'language']
pub struct Language {
pub mut:
	guild_id string @[primary; sql_type: 'VARCHAR(191)']
	language string @[attribute; sql_type: 'VARCHAR(191)']
}

pub struct LanguageRepo {
	Repo[Language]
}

pub fn new_language_model(conn orm.Connection) LanguageRepo {
	return LanguageRepo{
		Repo: Repo[Language]{conn}
	}
}

pub fn (this LanguageRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this LanguageRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_language_language'
			table:   'language'
			columns: ['language']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a guild's language. Returns true when a new row was inserted.
pub fn (this LanguageRepo) set(target_guild_id string, new_language string) !bool {
	mut existing := sql this.conn {
		select from Language where guild_id == target_guild_id limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update Language set language = new_language where guild_id == target_guild_id
		}!
		return false
	}
	data := Language{
		guild_id: target_guild_id
		language: new_language
	}
	sql this.conn {
		insert data into Language
	}!
	return true
}

// free releases heap-allocated strings owned by Language.
@[unsafe]
pub fn (mut l Language) free() {
	unsafe {
		l.guild_id.free()
		l.language.free()
	}
}
