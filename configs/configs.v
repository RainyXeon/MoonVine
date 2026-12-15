module configs

import yaml
import database as db
import os

pub struct BotConfig {
pub:
	token       string
	embed_color string = '#2B2D31'
	owner_id    string
	admin       []string
	language    string = 'en'
	debug_mode  bool
	verbose_mode bool
}

pub struct MessageContentCommand {
pub:
	enable bool
	prefix string = 'd!'
}

pub struct MessageContent {
pub:
	enable   bool
	commands MessageContentCommand
}

pub struct Utils {
pub:
	delete_msg_timeout int = 3000
}

pub struct LogChannel {
pub:
	premium_log string
	guild_log   string
	global_log  string
}

pub struct Config {
pub:
	bot             BotConfig
	database        db.DbConfig
	message_content MessageContent
	utils           Utils
	log_channel     LogChannel
}

const default_config_yaml = "bot:
  token: ''
  embed_color: '#2B2D31'
  owner_id: ''
  admin: []
  language: 'en'
  debug_mode: false
	verbose_mode: false

database:
  driver: 'sqlite'
	dbname: 'app.db'

message_content:
  enable: false
  commands:
    enable: false
    prefix: 'd!'

utils:
	delete_msg_timeout: 3000

log_channel:
	premium_log: ''
	guild_log: ''
	global_log: ''
"

pub fn reader() !Config {
	path := 'app.yml'

	if !os.exists(path) {
		os.write_file(path, default_config_yaml)!
		return Config{}
	}

	return yaml.decode_file[Config](path)
}

// free releases heap-allocated strings and arrays owned by Config.
@[unsafe]
pub fn (mut c Config) free() {
	unsafe {
		c.bot.token.free()
		c.bot.embed_color.free()
		c.bot.owner_id.free()
		mut admins := c.bot.admin
		admins.free()
		c.bot.language.free()
		c.database.free()
		c.message_content.commands.prefix.free()
		c.log_channel.premium_log.free()
		c.log_channel.guild_log.free()
		c.log_channel.global_log.free()
	}
}
