module init

import context
import database
import database.models

pub struct Database {
pub mut:
	app &context.App
}

pub fn new_database(mut app context.App) &Database {
	return &Database{
		app: app
	}
}

pub fn (mut this Database) initialize() ! {
	this.app.log_debug('[Initialize]: [Database]: Setting up. Driver: ' + this.app.configs.database.driver)

	this.app.db = database.connect(this.app.configs.database) or {
		return error('Failed to connect to database: ${err}')
	}

	this.app.db.ping() or {
		return error('Database is not responding: ${err}')
	}

	this.app.log_debug('[Initialize]: [Database]: Setting up tables.')

	this.setup_tables()!

	this.app.log_debug('[Initialize]: [Database]: Finished setting up.')
}

fn (mut this Database) setup_table[T](table_name string) ! {
	this.app.log_debug("[Initialize]: [Database]: Setting up '${table_name}' table.")
	models.new_repo[T](this.app.db.conn).create_table() or {
		return error("Database cannot create '${table_name}' table: ${err}")
	}
}

fn (mut this Database) setup_tables() ! {
	this.app.db.mutex.@lock()
	defer {
		this.app.db.mutex.unlock()
	}

	this.setup_table[models.AutoReconnect]('auto_reconnect')!
	this.setup_table[models.GuildBlacklist]('guild_blacklist')!
	this.setup_table[models.UserBlacklist]('user_blacklist')!
	this.setup_table[models.Code]('code')!
	this.setup_table[models.GuildPremium]('guild_premium')!
	this.setup_table[models.Language]('language')!
	this.setup_table[models.MaxLength]('max_length')!
	this.setup_table[models.Playlist]('playlist')!
	this.setup_table[models.Prefix]('prefix')!
	this.setup_table[models.UserPremium]('user_premium')!
	this.setup_table[models.InteractiveMusic]('interactive_music')!
	this.setup_table[models.SongNoti]('song_noti')!
}
