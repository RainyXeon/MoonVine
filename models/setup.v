module models

import orm

@[table: 'setup']
pub struct Setup {
pub mut:
	guild_id   string @[primary]
	enable     bool   @[attribute]
	channel_id string @[attribute]
	playmsg    string @[attribute]
	voice_id   string @[attribute]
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
