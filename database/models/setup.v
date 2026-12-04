module models

import orm

@[table: 'setup']
pub struct Setup {
pub mut:
	guild_id   string @[primary; sql_type: 'VARCHAR(191)']
	enable     bool   @[attribute]
	channel_id string @[attribute; sql_type: 'VARCHAR(191)']
	playmsg    string @[attribute]
	voice_id   string @[attribute; sql_type: 'VARCHAR(191)']
	category   string @[attribute]
}

pub struct SetupRepo {
	Repo[Setup]
}

pub fn new_setup_model(conn orm.Connection) SetupRepo {
	return SetupRepo{
		Repo: Repo[Setup]{conn}
	}
}

pub fn (this SetupRepo) create_table() ! {
	this.Repo.create_table()!
	this.create_indexes()!
}

pub fn (this SetupRepo) create_indexes() ! {
	this.ensure_indexes([
		IndexDefinition{
			name:    'idx_setup_channel_id'
			table:   'setup'
			columns: ['channel_id']
		},
		IndexDefinition{
			name:    'idx_setup_voice_id'
			table:   'setup'
			columns: ['voice_id']
		},
		IndexDefinition{
			name:    'idx_setup_enable'
			table:   'setup'
			columns: ['enable']
		},
	])!
}

// Insert or update a guild's Setup
pub fn (this SetupRepo) set(data Setup) ! {
	existing := sql this.conn {
		select from Setup where guild_id == data.guild_id limit 1
	}!

	if existing.len > 0 {
		sql this.conn {
			update Setup set
				enable = data.enable,
				channel_id = data.channel_id,
				playmsg = data.playmsg,
				voice_id = data.voice_id,
				category = data.category
			where guild_id == data.guild_id
		}!
	} else {
		sql this.conn {
			insert data into Setup
		}!
	}
}
