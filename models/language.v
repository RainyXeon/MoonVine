module models

import orm

@[table: 'language']
pub struct Language {
pub mut:
	guild_id string @[primary]
	language string @[attribute]
}

pub struct LanguageRepo {
	Repo[Language]
}

pub fn new_language_model(conn orm.Connection) LanguageRepo {
	return LanguageRepo{
		Repo: Repo[Language]{conn}
	}
}

// Insert or update a guild's language. Returns true when a new row was inserted.
pub fn (this LanguageRepo) set(target_guild_id string, new_language string) !bool {
	existing := sql this.conn {
		select from Language where guild_id == target_guild_id limit 1
	}!

	if existing.len > 0 {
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
