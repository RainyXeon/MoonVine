module utils

import libs.lunalink

pub fn get_lunalink_drivers_from_name(name string) lunalink.Driver {
	return match name {
		'lavalink@4' { lunalink.LavalinkV4Driver{} }
		else { lunalink.LavalinkV4Driver{} }
	}
}
