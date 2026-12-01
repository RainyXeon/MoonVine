module context

import sync

pub struct AppCache {
pub mut:
	guild_prefixes  map[string]string = map[string]string{}
	guild_languages map[string]string = map[string]string{}
	mutex           sync.RwMutex
}
