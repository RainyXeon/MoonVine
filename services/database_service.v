module services

import context
import database
import models

pub struct DatabaseService {
pub mut:
	app &context.App
}

pub fn new_database_service(mut app context.App) &DatabaseService {
	return &DatabaseService{
		app: app
	}
}

pub fn (mut this DatabaseService) execute() ! {
	this.app.log_debug('[Database Service] Setting up. Driver: ' + this.app.configs.database.driver)

	this.app.db = database.connect(this.app.configs.database) or {
		return error('Failed to connect to database: ${err}')
	}

	this.app.db.ping() or {
		return error('Database is not responding: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up tables.')

	this.setup_tables()!

	this.app.log_debug('[Database Service] Finished setting up.')
}

fn (this DatabaseService) setup_tables() ! {
	this.app.log_debug('[Database Service] Setting up [auto_reconnect] table.')
	models.AutoReconnect{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [blacklist] table.')
	models.Blacklist{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [code] table.')
	models.Code{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [guild_premium] table.')
	models.GuildPremium{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [language] table.')
	models.Language{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [max_length] table.')
	models.MaxLength{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [playlist] table.')
	models.Playlist{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [prefix] table.')
	models.Prefix{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [premium] table.')
	models.Premium{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [setup] table.')
	models.Setup{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_debug('[Database Service] Setting up [song_noti] table.')
	models.SongNoti{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}
}
