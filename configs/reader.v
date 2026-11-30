module configs

import yaml

pub fn reader() !Config {
	return yaml.decode_file[Config]('app.yml')
}
