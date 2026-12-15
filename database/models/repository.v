module models

import orm

pub struct Repo[T] {
	conn orm.Connection
}

pub fn new_repo[T](conn orm.Connection) Repo[T] {
	return Repo[T]{
		conn: conn
	}
}

pub struct IndexDefinition {
pub:
	name    string
	table   string
	columns []string
}

// ensure_indexes creates standard non-unique SQL indexes idempotently across SQLite, PostgreSQL, and MySQL.
pub fn ensure_indexes(conn orm.Connection, indexes []IndexDefinition) ! {
	mut db_conn := conn
	for idx in indexes {
		if idx.name == '' || idx.table == '' || idx.columns.len == 0 {
			continue
		}
		cols := idx.columns.join(', ')
		query := 'CREATE INDEX ${idx.name} ON ${idx.table} (${cols})'
		unsafe { cols.free() }
		db_conn.execute(query) or {
			msg := err.msg().to_lower()
			already := msg.contains('already exists') || msg.contains('duplicate key name')
			unsafe {
				msg.free()
				query.free()
			}
			if already {
				continue
			}
			return err
		}
		unsafe { query.free() }
	}
}

@[unsafe]
fn free_index_definitions(mut defs []IndexDefinition) {
	for mut d in defs {
		unsafe { (&array(&d.columns)).free() }
	}
	unsafe { (&array(&defs)).free() }
}

@[unsafe]
fn free_rows_buffer[T](rows []T) {
	unsafe { (&array(&rows)).free() }
}

pub fn (r Repo[T]) ensure_indexes(indexes []IndexDefinition) ! {
	ensure_indexes(r.conn, indexes)!
}

pub fn (r Repo[T]) create_table() ! {
	sql r.conn {
		create table T
	}!
}

pub fn (r Repo[T]) drop_table() ! {
	sql r.conn {
		drop table T
	}!
}

pub fn (r Repo[T]) get(id string) !T {
	rows := sql r.conn {
		select from T where guild_id == id limit 1
	}!
	if rows.len == 0 {
		unsafe { free_rows_buffer(rows) }
		return error('${typeof[T]().name} not found for guild ${id}')
	}
	res := rows[0]
	unsafe { free_rows_buffer(rows) }
	return res
}

pub fn (r Repo[T]) all() ![]T {
	return sql r.conn {
		select from T
	}!
}

pub fn (r Repo[T]) insert(data T) ! {
	sql r.conn {
		insert data into T
	}!
}

pub fn (r Repo[T]) delete(id string) ! {
	sql r.conn {
		delete from T where guild_id == id
	}!
}

pub fn (r Repo[T]) delete_all() ! {
	sql r.conn {
		delete from T where guild_id != ''
	}!
}
