module database

import orm
import db.sqlite
import db.pg
import db.mysql
import sync

pub struct Database {
pub mut:
	conn  orm.Connection
	mutex sync.Mutex
	close fn () ! = unsafe { nil }
}

pub enum DbDriver {
	sqlite
	postgres
	mysql
}

pub struct DbConfig {
pub:
	driver   string = DbDriver.sqlite.str()
	host     string = '127.0.0.1'
	port     u32
	user     string = 'root'
	password string
	dbname   string = 'app.db'
}

pub fn connect(cfg DbConfig) !Database {
	match cfg.driver {
		'sqlite' {
			mut db := sqlite.connect(cfg.dbname)!
			return Database{
				conn:  db
				close: fn [mut db] () ! {
					db.close()!
				}
			}
		}
		'postgres' {
			mut db := pg.connect(pg.Config{
				host:     cfg.host
				port:     int(if cfg.port == 0 { 5432 } else { cfg.port })
				user:     cfg.user
				password: cfg.password
				dbname:   cfg.dbname
			})!
			return Database{
				conn:  db
				close: fn [mut db] () ! {
					db.close()!
				}
			}
		}
		'mysql' {
			mut db := mysql.connect(mysql.Config{
				host:     cfg.host
				port:     if cfg.port == 0 { u32(3306) } else { cfg.port }
				username: cfg.user
				password: cfg.password
				dbname:   cfg.dbname
			})!
			return Database{
				conn:  db
				close: fn [mut db] () ! {
					db.close()!
				}
			}
		}
		else {
			mut db := sqlite.connect(cfg.dbname)!
			return Database{
				conn:  db
				close: fn [mut db] () ! {
					db.close()!
				}
			}
		}
	}
}

pub fn (mut db Database) ping() ! {
	db.mutex.@lock()
	defer {
		db.mutex.unlock()
	}
	db.conn.execute('SELECT 1')!
}

pub fn resolve_string_driver(driver_name string) database.DbDriver {
	return match driver_name {
		'postgres' { database.DbDriver.postgres }
		'mysql' { database.DbDriver.mysql }
		else { database.DbDriver.sqlite }
	}
}
