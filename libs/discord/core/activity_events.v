module core

// ActivityTimestamps holds Unix start and end timestamps for an activity.
pub struct ActivityTimestamps {
pub:
	start ?int
	end   ?int
}

// ActivityEmoji represents an emoji shown on a custom status activity.
pub struct ActivityEmoji {
pub:
	name     string
	id       ?string
	animated ?bool
}

// ActivityParty describes the current party and capacity of an activity.
pub struct ActivityParty {
pub:
	id   ?string
	size ?[]int
}

// ActivityAssets defines large and small image assets and hover text for an activity.
pub struct ActivityAssets {
pub:
	large_image ?string
	large_text  ?string
	small_image ?string
	small_text  ?string
}

// ActivitySecrets holds join, spectate, and match tokens for rich presence actions.
pub struct ActivitySecrets {
pub:
	join     ?string
	spectate ?string
	match_   ?string @[json: 'match']
}

// ActivityButton defines a clickable button displayed on an activity.
pub struct ActivityButton {
pub:
	label string
	url   string
}

// Activity represents a Discord user presence activity payload.
pub struct Activity {
pub:
	name           string
	activity_type  int @[json: 'type']
	url            ?string
	created_at     int
	timestamps     ?ActivityTimestamps
	application_id ?string
	details        ?string
	state          ?string
	emoji          ?ActivityEmoji
	party          ?ActivityParty
	assets         ?ActivityAssets
	secrets        ?ActivitySecrets
	instance       ?bool
	flags          ?int
	buttons        ?[]ActivityButton
}

// PresenceUpdateEvent represents a PRESENCE_UPDATE gateway dispatch payload.
pub struct PresenceUpdateEvent {
pub:
	user          PartialPresenceUser
	guild_id      ?string
	status        string
	activities    []Activity
	client_status ClientStatus
}

// PartialPresenceUser identifies the user referenced in a presence update event.
pub struct PartialPresenceUser {
pub:
	id string
}

// PresenceStatus enumerates Discord online status values.
pub enum PresenceStatus {
	online
	dnd
	idle
	invisible
}

// ActivityType enumerates Discord rich presence activity type codes.
pub enum ActivityType {
	game      = 0
	streaming = 1
	listening = 2
	watching  = 3
	custom    = 4
	competing = 5
}

// PresenceActivity describes an activity entry sent in a gateway presence update.
pub struct PresenceActivity {
pub mut:
	name          string
	activity_type int @[json: 'type']
	url           ?string
}

// new_presence_activity constructs a PresenceActivity with the given name and activity type.
pub fn new_presence_activity(name string, activity_type ActivityType) PresenceActivity {
	return PresenceActivity{
		name:          name
		activity_type: int(activity_type)
	}
}

// PresenceUpdateParams configures the bot's status and activities sent over the gateway.
pub struct PresenceUpdateParams {
pub mut:
	activities []PresenceActivity
	status     PresenceStatus = .online
	since      ?i64
	afk        bool
}

// str returns the wire string representation of status.
pub fn (status PresenceStatus) str() string {
	return match status {
		.online { 'online' }
		.dnd { 'dnd' }
		.idle { 'idle' }
		.invisible { 'invisible' }
	}
}
