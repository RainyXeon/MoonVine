module utils

import app.database

// is_db_available reports whether db has an active connection that responds to a ping.
pub fn is_db_available(mut db database.Database) bool {
	if isnil(voidptr(db.close)) {
		return false
	}
	db.ping() or { return false }
	return true
}
