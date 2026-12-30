module configs

import yaml
import app.database as db
import os
import libs.lunalink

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

pub struct PlayerNodesConfig {
pub mut:
	name                   string = 'main'
	host                   string = '127.0.0.1'
	port                   int    = 2333
	password               string = 'youshallnotpass'
	secure                 bool
	client_name            string = lunalink.default_client_name
	reconnect_delay_ms     int    = lunalink.default_reconnect_delay_ms
	max_reconnect_attempts int    = lunalink.default_max_reconnect_attempts
	resume_session_id      string
	driver                 string = 'lavalink@v4'
}

pub struct PlayerConfig {
pub:
	avoid_suspend       bool     = true
	autocomplete_search []string = ['yorushika', 'yoasobi', 'clairo', 'the weeknd']
	search_engine       string   = 'ytsearch'
	nodes               []PlayerNodesConfig
}

pub struct Config {
pub:
	bot             BotConfig
	player          PlayerConfig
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

player:
	search_engine: 'ytsearch'
	autocomplete_search: ['yorushika', 'yoasobi', 'clairo', 'the weeknd']
	nodes:
    - host: 'IP'
      port: 2333
      name: 'Name'
      password: 'Password'
      secure: false
      driver: 'lavalink@v4'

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
