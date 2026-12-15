module models

import orm

@[table: 'code']
pub struct Code {
pub mut:
	code       string @[primary; sql_type: 'VARCHAR(191)']
	plan       string @[attribute; sql_type: 'VARCHAR(191)']
	expires_at i64    @[attribute] // Store Unix timestamp in ms/s, or -1 (or 0) for 'lifetime'
}

pub struct CodeRepo {
	Repo[Code]
}

pub fn new_code_model(conn orm.Connection) CodeRepo {
	return CodeRepo{
		Repo: Repo[Code]{conn}
	}
}

pub fn (this CodeRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this CodeRepo) create_indexes() ! {
	mut defs := [
		IndexDefinition{
			name:    'idx_code_expires_at'
			table:   'code'
			columns: ['expires_at']
		},
		IndexDefinition{
			name:    'idx_code_plan'
			table:   'code'
			columns: ['plan']
		},
	]
	defer {
		unsafe { free_index_definitions(mut defs) }
	}
	this.ensure_indexes(defs)!
}

// Insert or update a Code
pub fn (this CodeRepo) set(data Code) ! {
	mut existing := sql this.conn {
		select from Code where code == data.code limit 1
	}!
	has_existing := existing.len > 0
	for mut row in existing {
		unsafe { row.free() }
	}
	unsafe { free_rows_buffer(existing) }

	if has_existing {
		sql this.conn {
			update Code set
				plan = data.plan,
				expires_at = data.expires_at
			where code == data.code
		}!
	} else {
		sql this.conn {
			insert data into Code
		}!
	}
}

// Get a single Code by code
pub fn (this CodeRepo) get(target_code string) !Code {
	rows := sql this.conn {
		select from Code where code == target_code limit 1
	}!
	if rows.len == 0 {
		unsafe { free_rows_buffer(rows) }
		return error('Code not found: ${target_code}')
	}
	res := rows[0]
	unsafe { free_rows_buffer(rows) }
	return res
}

// Delete a single Code by code
pub fn (this CodeRepo) delete(target_code string) ! {
	sql this.conn {
		delete from Code where code == target_code
	}!
}

// free releases heap-allocated strings owned by Code.
@[unsafe]
pub fn (mut c Code) free() {
	unsafe {
		c.code.free()
		c.plan.free()
	}
}
