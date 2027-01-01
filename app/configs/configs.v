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
	default_volume      int      = 100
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
  default_volume: 100
  nodes:
    - host: '127.0.0.1'
      port: 2333
      name: 'Lavalink'
      password: 'youshallnotpass'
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

fn prompt_bot_token(prompt string) !string {
	for {
		raw := os.input_opt(prompt) or { return error('BOT_TOKEN_INPUT_EOF') }
		token := raw.trim_space()
		if token != '' {
			return token
		}
		println('Bot token cannot be empty. Please try again.')
	}
	return error('BOT_TOKEN_REQUIRED')
}

fn escape_yaml_single_quoted(val string) string {
	return val.replace("'", "''")
}

fn set_bot_token_in_yaml(raw string, token string) string {
	escaped := escape_yaml_single_quoted(token)
	mut lines := raw.split_into_lines()
	mut in_bot := false
	mut bot_idx := -1

	for i, line in lines {
		trimmed := line.trim_space()
		if trimmed == '' || trimmed.starts_with('#') {
			continue
		}
		indent := line.len - line.trim_left(' \t').len
		if indent == 0 {
			in_bot = trimmed == 'bot:' || trimmed.starts_with('bot:')
			if in_bot {
				bot_idx = i
			}
			continue
		}
		if in_bot && trimmed.starts_with('token:') {
			prefix := line[..indent]
			lines[i] = "${prefix}token: '${escaped}'"
			return lines.join('\n') + if raw.ends_with('\n') { '\n' } else { '' }
		}
	}

	if bot_idx >= 0 {
		lines.insert(bot_idx + 1, "  token: '${escaped}'")
		return lines.join('\n') + if raw.ends_with('\n') { '\n' } else { '' }
	}

	return "bot:\n  token: '${escaped}'\n\n" + raw
}

pub fn reader() !Config {
	path := 'app.yml'

	if !os.exists(path) {
		println('Guide (getting a bot token & inviting the bot): https://github.com/reactiflux/discord-irc/wiki/creating-a-discord-bot-&-getting-a-token')
		token := prompt_bot_token('Please paste your bot token here and press Enter: ')!
		content := default_config_yaml.replace("  token: ''", "  token: '${escape_yaml_single_quoted(token)}'")
		os.write_file(path, content)!
		return yaml.decode_file[Config](path)
	}

	cfg := yaml.decode_file[Config](path)!
	if cfg.bot.token.trim_space() == '' {
		println('Guide (getting a bot token & inviting the bot): https://github.com/reactiflux/discord-irc/wiki/creating-a-discord-bot-&-getting-a-token')
		token := prompt_bot_token('Bot token not found, please paste the token here and press Enter: ')!
		raw := os.read_file(path)!
		os.write_file(path, set_bot_token_in_yaml(raw, token))!
		return yaml.decode_file[Config](path)
	}

	return cfg
}
