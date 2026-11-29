module configs

import yaml

pub struct BotConfig {
pub:
	token       string
	embed_color string
	owner_id    string
	admin       []string
	language    string
	debug_mode  bool
}

pub struct Config {
pub:
	bot BotConfig
}

pub fn reader() !Config {
	return yaml.decode_file[Config]('app.yml')
}
