module core

// GuildScheduledEventCreateEvent represents a GUILD_SCHEDULED_EVENT_CREATE gateway payload.
pub struct GuildScheduledEventCreateEvent {
pub:
	id                   string
	guild_id             string
	channel_id           ?string
	creator_id           ?string
	name                 string
	description          ?string
	scheduled_start_time string
	scheduled_end_time   ?string
	privacy_level        int
	status               int
	entity_type          int
	entity_id            ?string
	entity_metadata      ?GuildScheduledEventEntityMetadata
	creator              ?User
	user_count           ?int
	image                ?string
}

// GuildScheduledEventUpdateEvent wraps an updated guild scheduled event payload.
pub struct GuildScheduledEventUpdateEvent {
pub:
	guild_scheduled_event GuildScheduledEvent
}

// GuildScheduledEventDeleteEvent wraps a deleted guild scheduled event payload.
pub struct GuildScheduledEventDeleteEvent {
pub:
	guild_scheduled_event GuildScheduledEvent
}

// GuildRoleDeleteEvent represents a GUILD_ROLE_DELETE gateway dispatch payload.
pub struct GuildRoleDeleteEvent {
pub:
	guild_id string
	role_id  string
}

// GuildMemberAddEvent represents a GUILD_MEMBER_ADD gateway event with optional client helpers.
pub struct GuildMemberAddEvent {
pub mut:
	client ?&Client @[skip]
pub:
	guild_id                     string
	user                         User
	nick                         ?string
	avatar                       ?string
	roles                        []string
	joined_at                    string
	premium_since                ?string
	deaf                         bool
	mute                         bool
	flags                        int
	pending                      ?bool
	permissions                  ?string
	communication_disabled_until ?string
}

// bind attaches client so convenience methods on this event can invoke REST endpoints.
pub fn (mut m GuildMemberAddEvent) bind(client &Client) {
	m.client = client
}

// add_role grants role_id to this member.
pub fn (m &GuildMemberAddEvent) add_role(role_id string, reason ?string) ! {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	c.guilds.add_member_role(m.guild_id, m.user.id, role_id, reason)!
}

// remove_role revokes role_id from this member.
pub fn (m &GuildMemberAddEvent) remove_role(role_id string, reason ?string) ! {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	c.guilds.remove_member_role(m.guild_id, m.user.id, role_id, reason)!
}

// kick removes this member from the guild.
pub fn (m &GuildMemberAddEvent) kick(reason ?string) ! {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	c.guilds.remove_member(m.guild_id, m.user.id, reason)!
}

// ban bans this member from the guild with optional message deletion window and reason.
pub fn (m &GuildMemberAddEvent) ban(delete_message_seconds ?int, reason ?string) ! {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	c.guilds.create_ban(m.guild_id, m.user.id, delete_message_seconds, reason)!
}

// timeout sets or clears this member's communication timeout timestamp.
pub fn (m &GuildMemberAddEvent) timeout(until ?string, reason ?string) !GuildMember {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	return c.guilds.modify_member(m.guild_id, m.user.id, GuildMemberModifyParams{
		communication_disabled_until: until
	}, reason)
}

// set_nickname updates or clears this member's guild nickname.
pub fn (m &GuildMemberAddEvent) set_nickname(nick ?string, reason ?string) !GuildMember {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	return c.guilds.modify_member(m.guild_id, m.user.id, GuildMemberModifyParams{
		nick: nick
	}, reason)
}

// send_dm opens a DM channel with this member and sends payload.
pub fn (m &GuildMemberAddEvent) send_dm(payload MessagePayload) !Message {
	c := m.client or { return error('GuildMemberAddEvent is not bound to a Client') }
	dm := c.users.create_dm(m.user.id)!
	return c.channels.send_message(dm.id, payload.to_params())
}

// display_name returns the member's nickname, global name, or username in priority order.
pub fn (m &GuildMemberAddEvent) display_name() string {
	return m.nick or { m.user.global_name or { m.user.username } }
}

// GuildMemberUpdateEvent represents a GUILD_MEMBER_UPDATE gateway event with optional client helpers.
pub struct GuildMemberUpdateEvent {
pub mut:
	client ?&Client @[skip]
pub:
	guild_id                     string
	roles                        []string
	user                         User
	nick                         ?string
	avatar                       ?string
	joined_at                    ?string
	premium_since                ?string
	deaf                         ?bool
	mute                         ?bool
	pending                      ?bool
	communication_disabled_until ?string
}

// bind attaches client so convenience methods on this event can invoke REST endpoints.
pub fn (mut m GuildMemberUpdateEvent) bind(client &Client) {
	m.client = client
}

// add_role grants role_id to this member.
pub fn (m &GuildMemberUpdateEvent) add_role(role_id string, reason ?string) ! {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	c.guilds.add_member_role(m.guild_id, m.user.id, role_id, reason)!
}

// remove_role revokes role_id from this member.
pub fn (m &GuildMemberUpdateEvent) remove_role(role_id string, reason ?string) ! {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	c.guilds.remove_member_role(m.guild_id, m.user.id, role_id, reason)!
}

// kick removes this member from the guild.
pub fn (m &GuildMemberUpdateEvent) kick(reason ?string) ! {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	c.guilds.remove_member(m.guild_id, m.user.id, reason)!
}

// ban bans this member from the guild with optional message deletion window and reason.
pub fn (m &GuildMemberUpdateEvent) ban(delete_message_seconds ?int, reason ?string) ! {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	c.guilds.create_ban(m.guild_id, m.user.id, delete_message_seconds, reason)!
}

// timeout sets or clears this member's communication timeout timestamp.
pub fn (m &GuildMemberUpdateEvent) timeout(until ?string, reason ?string) !GuildMember {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	return c.guilds.modify_member(m.guild_id, m.user.id, GuildMemberModifyParams{
		communication_disabled_until: until
	}, reason)
}

// set_nickname updates or clears this member's guild nickname.
pub fn (m &GuildMemberUpdateEvent) set_nickname(nick ?string, reason ?string) !GuildMember {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	return c.guilds.modify_member(m.guild_id, m.user.id, GuildMemberModifyParams{
		nick: nick
	}, reason)
}

// send_dm opens a DM channel with this member and sends payload.
pub fn (m &GuildMemberUpdateEvent) send_dm(payload MessagePayload) !Message {
	c := m.client or { return error('GuildMemberUpdateEvent is not bound to a Client') }
	dm := c.users.create_dm(m.user.id)!
	return c.channels.send_message(dm.id, payload.to_params())
}

// display_name returns the member's nickname, global name, or username in priority order.
pub fn (m &GuildMemberUpdateEvent) display_name() string {
	return m.nick or { m.user.global_name or { m.user.username } }
}

// GuildRoleCreateEvent represents a GUILD_ROLE_CREATE gateway dispatch payload.
pub struct GuildRoleCreateEvent {
pub:
	guild_id string
	role     Role
}

// GuildRoleUpdateEvent represents a GUILD_ROLE_UPDATE gateway dispatch payload.
pub struct GuildRoleUpdateEvent {
pub:
	guild_id string
	role     Role
}

// GuildScheduledEventUserAddEvent reports a user subscribing to a guild scheduled event.
pub struct GuildScheduledEventUserAddEvent {
pub:
	guild_scheduled_event_id string
	user_id                  string
	guild_id                 string
}

// GuildScheduledEventUserRemoveEvent reports a user unsubscribing from a guild scheduled event.
pub struct GuildScheduledEventUserRemoveEvent {
pub:
	guild_scheduled_event_id string
	user_id                  string
	guild_id                 string
}

// GuildSoundboardSoundCreateEvent wraps a newly created guild soundboard sound.
pub struct GuildSoundboardSoundCreateEvent {
pub:
	guild_id         string
	soundboard_sound SoundboardSound
}

// GuildSoundboardSoundUpdateEvent wraps an updated guild soundboard sound.
pub struct GuildSoundboardSoundUpdateEvent {
pub:
	guild_id         string
	soundboard_sound SoundboardSound
}

// GuildSoundboardSoundDeleteEvent identifies a deleted guild soundboard sound.
pub struct GuildSoundboardSoundDeleteEvent {
pub:
	guild_id string
	sound_id string
}

// GuildDeleteEvent represents a GUILD_DELETE gateway event and optional cached guild snapshot.
pub struct GuildDeleteEvent {
pub:
	id          string
	unavailable ?bool
pub mut:
	guild ?Guild @[json: '-']
}

// GuildAuditLogEntryCreateEvent represents a GUILD_AUDIT_LOG_ENTRY_CREATE gateway payload.
pub struct GuildAuditLogEntryCreateEvent {
pub:
	guild_id    string
	user_id     ?string
	id          string
	action_type int
	target_id   ?string
	changes     ?[]AuditLogChange
	options     ?OptionalAuditEntryInfo
	reason      ?string
}

// GuildEmojisUpdateEvent represents a GUILD_EMOJIS_UPDATE gateway dispatch payload.
pub struct GuildEmojisUpdateEvent {
pub:
	guild_id string
	emojis   []Emoji
}

// GuildStickersUpdateEvent represents a GUILD_STICKERS_UPDATE gateway dispatch payload.
pub struct GuildStickersUpdateEvent {
pub:
	guild_id string
	stickers []Sticker
}

// GuildIntegrationsUpdateEvent represents a GUILD_INTEGRATIONS_UPDATE gateway dispatch payload.
pub struct GuildIntegrationsUpdateEvent {
pub:
	guild_id string
}

// GuildUpdateEvent wraps an updated guild payload.
pub struct GuildUpdateEvent {
	guild Guild
}

// GuildBanEvent represents a GUILD_BAN_ADD or GUILD_BAN_REMOVE gateway dispatch payload.
pub struct GuildBanEvent {
pub:
	guild_id string
	user     User
}

// GuildMemberRemoveEvent represents a GUILD_MEMBER_REMOVE gateway dispatch payload.
pub struct GuildMemberRemoveEvent {
pub:
	guild_id string
	user     User
}

// GuildMembersChunkEvent represents a GUILD_MEMBERS_CHUNK gateway dispatch payload.
pub struct GuildMembersChunkEvent {
pub:
	guild_id    string
	members     []GuildMember
	chunk_index int
	chunk_count int
	not_found   ?[]string
	presences   ?[]PresenceUpdateEvent
	nonce       ?string
}

// GuildRoleEvent wraps a guild ID and role for role create or update events.
pub struct GuildRoleEvent {
pub:
	guild_id string
	role     Role
}

// UserUpdateEvent wraps an updated user payload.
pub struct UserUpdateEvent {
pub:
	user User
}

// IntegrationEvent identifies a guild integration in integration gateway events.
pub struct IntegrationEvent {
pub:
	guild_id       string
	id             string
	application_id ?string
}

// ScheduledEventUserEvent represents a user add or remove payload for a scheduled event.
pub struct ScheduledEventUserEvent {
pub:
	guild_scheduled_event_id string
	user_id                  string
	guild_id                 string
	member                   ?GuildMember
}
