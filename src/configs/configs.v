module configs

import yaml
import src.database as db
import os

pub struct BotConfig {
pub:
	token        string
	embed_color  string = '#2B2D31'
	owner_id     string
	admin        []string
	language     string = 'en'
	debug_mode   bool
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

pub struct PlayerEmojisConfig {
pub mut:
	play     string = '▶️'
	pause    string = '⏸️'
	loop     string = '🔁'
	shuffle  string = '🔀'
	stop     string = '⏹️'
	skip     string = '⏩'
	previous string = '⏪'
	voldown  string = '🔉'
	volup    string = '🔊'
	queue    string = '📋'
	delete   string = '🗑'
}

pub struct GlobalEmojisConfig {
pub mut:
	arrow_next     string = '➡'
	arrow_previous string = '⬅'
}

pub struct EmojisConfig {
pub mut:
	player PlayerEmojisConfig
	global GlobalEmojisConfig
}

pub struct Config {
pub:
	bot             BotConfig
	database        db.DbConfig
	message_content MessageContent
	utils           Utils
	log_channel     LogChannel
	emojis          EmojisConfig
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

emojis:
  player:
    play: '▶️'
    pause: '⏸️'
    loop: '🔁'
    shuffle: '🔀'
    stop: '⏹️'
    skip: '⏩'
    previous: '⏪'
    voldown: '🔉'
    volup: '🔊'
    queue: '📋'
    delete: '🗑'
  global:
    arrow_next: '➡'
    arrow_previous: '⬅'
"

pub fn reader() !Config {
	path := 'app.yml'

	if !os.exists(path) {
		os.write_file(path, default_config_yaml)!
		return Config{}
	}

	return yaml.decode_file[Config](path)
}
