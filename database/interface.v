module database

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
