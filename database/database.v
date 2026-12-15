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
			configure_sqlite(mut db)!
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

fn configure_sqlite(mut db sqlite.DB) ! {
	// Enable Write-Ahead Logging for concurrent reads + writes
	db.exec('PRAGMA journal_mode = WAL;')!
	// Wait up to 5 seconds instead of immediately failing if the DB is briefly busy
	db.exec('PRAGMA busy_timeout = 5000;')!
	// Recommended performance/safety balance when using WAL mode
	db.exec('PRAGMA synchronous = NORMAL;')!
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

// free releases heap-allocated strings owned by DbConfig.
@[unsafe]
pub fn (mut c DbConfig) free() {
	unsafe {
		c.driver.free()
		c.host.free()
		c.user.free()
		c.password.free()
		c.dbname.free()
	}
}

// free closes the underlying database connection if open.
@[unsafe]
pub fn (mut db Database) free() {
	if db.close != unsafe { nil } {
		db.close() or {}
		db.close = unsafe { nil }
	}
}
