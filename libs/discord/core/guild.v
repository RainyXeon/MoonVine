module core

// Guild represents a Discord server (guild) and its cached runtime state.
@[heap]
pub struct Guild {
pub mut:
	client       ?&Client @[skip]
	channels     ?[]Channel
	threads      ?[]Channel
	unavailable  ?bool
	joined_at    ?string
	large        ?bool
	member_count int
	voice_states ?[]VoiceStateEvent
	members      ?[]GuildMember
	presences    ?[]PresenceUpdateEvent
	roles        []Role
	stickers     ?[]Sticker
	emojis       []Emoji
pub:
	id                            string
	name                          string
	icon                          ?string
	owner                         ?bool
	owner_id                      string
	permissions                   ?string
	region                        ?string
	afk_channel_id                ?string
	afk_timeout                   int
	features                      []string
	application_id                ?string
	verification_level            int
	default_message_notifications int
	explicit_content_filter       int
	mfa_level                     int
	system_channel_id             ?string
	system_channel_flags          int
	rules_channel_id              ?string
	premium_tier                  int
	premium_subscription_count    ?int
	preferred_locale              string
	description                   ?string
	max_members                   ?int
	max_presences                 ?int
	nsfw_level                    int
	premium_progress_bar_enabled  bool
	incidents_data                ?IncidentsData
}

// UpdateVoiceStateParams configures a gateway OP 4 voice state update for a guild.
@[params]
pub struct UpdateVoiceStateParams {
pub:
	channel_id ?string // none = disconnect from voice
	self_mute  bool
	self_deaf  bool
}

// upsert_role inserts role into the guild's role list or replaces the existing entry with the same ID.
pub fn (mut g Guild) upsert_role(role Role) {
	for i, existing in g.roles {
		if existing.id == role.id {
			g.roles[i] = role
			return
		}
	}
	g.roles << role
}

// remove_role removes the role with role_id from the guild's cached role list.
pub fn (mut g Guild) remove_role(role_id string) {
	g.roles = g.roles.filter(it.id != role_id)
}

// merge_cached_state copies gateway-only cached fields from prev when absent on the updated guild payload.
pub fn (mut g Guild) merge_cached_state(prev Guild) {
	if g.joined_at == none {
		g.joined_at = prev.joined_at
	}
	if g.large == none {
		g.large = prev.large
	}
	if g.member_count == 0 {
		g.member_count = prev.member_count
	}
	if g.voice_states == none {
		g.voice_states = prev.voice_states
	}
	if g.members == none {
		g.members = prev.members
	}
	if g.channels == none {
		g.channels = prev.channels
	}
	if g.threads == none {
		g.threads = prev.threads
	}
	if g.presences == none {
		g.presences = prev.presences
	}
}

// set_voice_state sends a gateway OP 4 voice state update to join, move, mute, or disconnect in this guild.
pub fn (g &Guild) set_voice_state(params UpdateVoiceStateParams) ! {
	mut client := g.client or {
		return error('discord: guild ${g.id} has no attached client')
	}
	ch_json := if cid := params.channel_id { '"${cid}"' } else { 'null' }
	payload := '{"op":4,"d":{"guild_id":"${g.id}","channel_id":${ch_json},"self_mute":${params.self_mute},"self_deaf":${params.self_deaf}}}'
	client.gateway.write_ws(mut client.ws, payload)!
}

// update_voice_state upserts or removes a user's voice state entry in the guild cache.
pub fn (mut g Guild) update_voice_state(vs VoiceStateEvent) {
	mut states := g.voice_states or { []VoiceStateEvent{} }

	// If channel_id is none, the user left voice -> remove them
	if vs.channel_id == none {
		g.voice_states = states.filter(it.user_id != vs.user_id)
		return
	}

	// Otherwise upsert by user_id (joined, moved channel, or mute/deaf changed)
	for i, existing in states {
		if existing.user_id == vs.user_id {
			states[i] = vs
			g.voice_states = states
			return
		}
	}
	states << vs
	g.voice_states = states
}

// user_voice_channel_id returns the voice channel ID that user_id is currently connected to in this guild.
pub fn (g &Guild) user_voice_channel_id(user_id string) ?string {
	states := g.voice_states or { return none }
	for vs in states {
		if vs.user_id == user_id {
			return vs.channel_id
		}
	}
	return none
}

// channels returns all cached channels belonging to this guild.
pub fn (g &Guild) channels() []Channel {
	mut list := []Channel{}
	mut client := g.client or { return list }

	client.channels.cache.mutex.rlock()
	defer {
		client.channels.cache.mutex.runlock()
	}

	for _, ch in client.channels.cache.data {
		if (ch.guild_id or { '' }) == g.id {
			list << ch
		}
	}
	return list
}

// bind attaches client to the guild and any embedded channels and threads.
pub fn (mut g Guild) bind(client &Client) {
	g.client = client
	if mut chs := g.channels {
		for mut ch in chs {
			ch.client = client
		}
		g.channels = chs
	}
	if mut ths := g.threads {
		for mut th in ths {
			th.client = client
		}
		g.threads = ths
	}
}

// leave removes the current bot or user from this guild.
pub fn (g &Guild) leave() ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.users.leave_guild(g.id)!
}

// fetch_channels returns cached or fetched channels for this guild.
pub fn (g &Guild) fetch_channels() ![]Channel {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.fetch_channels(g.id)
}

// create_channel creates a new channel in this guild.
pub fn (g &Guild) create_channel(params ChannelCreateParams, reason ?string) !Channel {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.create_channel(g.id, params, reason)
}

// fetch_roles returns cached or fetched roles for this guild.
pub fn (g &Guild) fetch_roles() ![]Role {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.fetch_roles(g.id)
}

// fetch_member returns a cached or fetched guild member for user_id.
pub fn (g &Guild) fetch_member(user_id string) !GuildMember {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.fetch_member(g.id, user_id)
}

// kick removes user_id from this guild.
pub fn (g &Guild) kick(user_id string, reason ?string) ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.guilds.remove_member(g.id, user_id, reason)!
}

// ban bans user_id from this guild and optionally deletes recent messages.
pub fn (g &Guild) ban(user_id string, delete_message_seconds ?int, reason ?string) ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.guilds.create_ban(g.id, user_id, delete_message_seconds, reason)!
}

// unban removes a ban for user_id in this guild.
pub fn (g &Guild) unban(user_id string, reason ?string) ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.guilds.remove_ban(g.id, user_id, reason)!
}

// member looks up user_id in the guild's member caches without issuing an HTTP request.
pub fn (g &Guild) member(user_id string) ?GuildMember {
	mut client := g.client or { return none }
	if me_member := client.guilds.me_members.get(g.id) {
		if u := me_member.user {
			if u.id == user_id {
				return me_member
			}
		}
	}
	return client.guilds.member_cache.get('${g.id}:${user_id}')
}
