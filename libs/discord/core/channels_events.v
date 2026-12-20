module core

// ChannelInfoEvent reports updated status and voice metadata for guild channels.
pub struct ChannelInfoEvent {
pub:
	guild_id string
	channels []ChannelInfoItem
}

// ChannelInfoItem summarizes voice status, speakers, and audience size for a single channel.
pub struct ChannelInfoItem {
pub:
	id            string
	status        ?string
	speaker_ids   ?[]string
	audience_size ?int
}

// ChannelPinsUpdateEvent represents a CHANNEL_PINS_UPDATE gateway dispatch payload.
pub struct ChannelPinsUpdateEvent {
pub:
	guild_id           ?string
	channel_id         string
	last_pin_timestamp ?string
}

// ThreadListSyncEvent represents a THREAD_LIST_SYNC gateway dispatch payload.
pub struct ThreadListSyncEvent {
pub:
	guild_id    string
	channel_ids ?[]string
	threads     []Channel
	members     []ThreadMember
}

// ThreadMemberUpdateEvent represents a THREAD_MEMBER_UPDATE gateway dispatch payload.
pub struct ThreadMemberUpdateEvent {
pub:
	id             string
	user_id        ?string
	join_timestamp string
	flags          int
	guild_id       string
}

// ThreadMembersUpdateEvent represents a THREAD_MEMBERS_UPDATE gateway dispatch payload.
pub struct ThreadMembersUpdateEvent {
pub:
	id                 string
	guild_id           string
	member_count       int
	added_members      ?[]ThreadMember
	removed_member_ids ?[]string
}

// TypingStartEvent represents a TYPING_START gateway dispatch payload.
pub struct TypingStartEvent {
pub:
	channel_id string
	guild_id   ?string
	user_id    string
	timestamp  int
	member     ?GuildMember
}

// StageInstanceEvent wraps a stage instance create, update, or delete gateway payload.
pub struct StageInstanceEvent {
pub:
	guild_id       string
	stage_instance StageInstance
}

// ThreadCreateEvent represents a THREAD_CREATE gateway dispatch payload.
pub struct ThreadCreateEvent {
pub:
	id              string
	guild_id        ?string
	parent_id       ?string
	owner_id        ?string
	channel_type    int @[json: 'type']
	name            ?string
	thread_metadata ?ThreadMetadata
	member          ?ThreadMember
	newly_created   ?bool
}

// ThreadUpdateEvent represents a THREAD_UPDATE gateway dispatch payload.
pub struct ThreadUpdateEvent {
pub:
	id              string
	guild_id        ?string
	parent_id       ?string
	owner_id        ?string
	channel_type    int @[json: 'type']
	name            ?string
	thread_metadata ?ThreadMetadata
	member_count    ?int
	message_count   ?int
}

// ThreadDeleteEvent represents a THREAD_DELETE gateway dispatch payload.
pub struct ThreadDeleteEvent {
pub:
	id           string
	guild_id     ?string
	parent_id    ?string
	channel_type int @[json: 'type']
}

// InviteCreateEvent represents an INVITE_CREATE gateway dispatch payload.
pub struct InviteCreateEvent {
pub:
	channel_id  string
	code        string
	created_at  string
	guild_id    ?string
	inviter     ?User
	max_age     int
	max_uses    int
	target_type ?int
	target_user ?User
	temporary   bool
	uses        int
}

// InviteDeleteEvent represents an INVITE_DELETE gateway dispatch payload.
pub struct InviteDeleteEvent {
pub:
	channel_id string
	guild_id   ?string
	code       string
}
