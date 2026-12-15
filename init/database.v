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
	init_msg := '[Initialize]: [Database]: Setting up. Driver: ' + this.app.configs.database.driver
	this.app.log_debug(init_msg)
	unsafe { init_msg.free() }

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

	this.app.log_debug("[Initialize]: [Database]: Setting up 'auto_reconnect' table.")
	models.new_autoreconnect_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'guild_blacklist' table.")
	models.new_guild_blacklist_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'user_blacklist' table.")
	models.new_user_blacklist_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'code' table.")
	models.new_code_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'guild_premium' table.")
	models.new_guild_premium_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'language' table.")
	models.new_language_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'max_length' table.")
	models.new_max_length_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'playlist' table.")
	models.new_playlist_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'prefix' table.")
	models.new_prefix_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'user_premium' table.")
	models.new_user_premium_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'interactive_music' table.")
	models.new_interactive_music_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug("[Initialize]: [Database]: Setting up 'song_noti' table.")
	models.new_song_noti_model(this.app.db.conn).create_table() or {
		return error('Database cannot create table: ${err}')
	}
}
