module configs

import yaml
import database as db

pub struct BotConfig {
pub:
	token       string
	embed_color string = '#2B2D31'
	owner_id    string
	admin       []string
	language    string = 'en'
	debug_mode  bool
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

pub struct Config {
pub:
	bot             BotConfig
	database        db.DbConfig
	message_content MessageContent
}

pub fn reader() !Config {
	return yaml.decode_file[Config]('app.yml')
}
