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
	this.app.log_info('[Database Service] Setting up. Driver: ' + this.app.configs.database.driver)

	this.app.db = database.connect(this.app.configs.database) or {
		return error('Failed to connect to database: ${err}')
	}

	this.app.db.ping() or {
		return error('Database is not responding: ${err}')
	}

	this.app.log_info('[Database Service] Setting tables.')

	models.Prefix{}.create_table(this.app.db.conn) or {
		return error('Database cannot create table: ${err}')
	}

	this.app.log_info('[Database Service] Finished setting up.')
}
