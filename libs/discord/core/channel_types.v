module core

// Channel represents a Discord channel or thread along with optional client binding for convenience methods.
pub struct Channel {
pub mut:
	client   ?&Client @[skip]
	guild_id ?string
pub:
	id                                 string
	channel_type                       int @[json: 'type']
	position                           ?int
	permission_overwrites              ?[]PermissionOverwrite
	name                               ?string
	topic                              ?string
	nsfw                               ?bool
	last_message_id                    ?string
	bitrate                            ?int
	user_limit                         ?int
	rate_limit_per_user                ?int
	recipients                         ?[]User
	icon                               ?string
	owner_id                           ?string
	application_id                     ?string
	managed                            ?bool
	parent_id                          ?string
	last_pin_timestamp                 ?string
	rtc_region                         ?string
	video_quality_mode                 ?int
	message_count                      ?int
	member_count                       ?int
	thread_metadata                    ?ThreadMetadata
	member                             ?ThreadMember
	newly_created                      ?bool
	default_auto_archive_duration      ?int
	permissions                        ?string
	flags                              ?int
	total_message_sent                 ?int
	available_tags                     ?[]ForumTag
	applied_tags                       ?[]string
	default_reaction_emoji             ?DefaultReaction
	default_thread_rate_limit_per_user ?int
	default_sort_order                 ?int
	default_forum_layout               ?int
}

// send posts a message payload to this channel.
pub fn (ch &Channel) send(payload MessagePayload) !Message {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.send_message(ch.id, payload.to_params())
}

// fetch_message retrieves a single message by ID from this channel.
pub fn (ch &Channel) fetch_message(message_id string) !Message {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.fetch_message(ch.id, message_id)
}

// fetch_messages lists messages in this channel matching params.
pub fn (ch &Channel) fetch_messages(params MessageQueryParams) ![]Message {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.fetch_messages(ch.id, params)
}

// delete_messages_bulk deletes 2 to 100 recent messages from this channel.
pub fn (ch &Channel) delete_messages_bulk(message_ids []string) ! {
	c := ch.client or { return error('Channel is not bound to a Client') }
	c.channels.delete_messages_bulk(ch.id, message_ids)!
}

// trigger_typing sends a typing indicator to this channel.
pub fn (ch &Channel) trigger_typing() ! {
	c := ch.client or { return error('Channel is not bound to a Client') }
	c.channels.trigger_typing(ch.id)!
}

// fetch_pins lists pinned messages in this channel.
pub fn (ch &Channel) fetch_pins() ![]Message {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.fetch_pins(ch.id)
}

// edit modifies this channel's settings.
pub fn (ch &Channel) edit(params ChannelEditParams, reason ?string) !Channel {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.edit(ch.id, params, reason)
}

// delete deletes or closes this channel.
pub fn (ch &Channel) delete(reason ?string) !Channel {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.delete(ch.id, reason)
}

// edit_overwrite sets permission overwrites for a role or member on this channel.
pub fn (ch &Channel) edit_overwrite(target_id string, overwrite EditChannelPermissionsParams, reason ?string) ! {
	c := ch.client or { return error('Channel is not bound to a Client') }
	c.channels.edit_overwrite(ch.id, target_id, overwrite, reason)!
}

// delete_overwrite removes permission overwrites for a role or member on this channel.
pub fn (ch &Channel) delete_overwrite(target_id string, reason ?string) ! {
	c := ch.client or { return error('Channel is not bound to a Client') }
	c.channels.delete_overwrite(ch.id, target_id, reason)!
}

// create_invite creates an invite link targeting this channel.
pub fn (ch &Channel) create_invite(params CreateInviteParams, reason ?string) !Invite {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.create_invite(ch.id, params, reason)
}

// create_webhook creates a webhook attached to this channel.
pub fn (ch &Channel) create_webhook(params CreateWebhookParams, reason ?string) !Webhook {
	c := ch.client or { return error('Channel is not bound to a Client') }
	return c.channels.create_webhook(ch.id, params, reason)
}

// is_thread reports whether the channel type is a public, private, or announcement thread.
pub fn (ch &Channel) is_thread() bool {
	return ch.channel_type in [10, 11, 12]
}

// is_dm reports whether the channel is a direct message or group DM channel.
pub fn (ch &Channel) is_dm() bool {
	return ch.channel_type in [1, 3]
}

// is_text_based reports whether the channel type supports sending text messages.
pub fn (ch &Channel) is_text_based() bool {
	return ch.channel_type in [0, 1, 2, 3, 5, 10, 11, 12, 13]
}

// ThreadMetadata holds archive, lock, and invite metadata for a thread channel.
pub struct ThreadMetadata {
pub:
	archived              bool
	auto_archive_duration int
	archive_timestamp     string
	locked                bool
	invitable             ?bool
	create_timestamp      ?string
}

// ThreadMember represents a user's membership state within a thread channel.
pub struct ThreadMember {
pub:
	id             ?string
	user_id        ?string
	join_timestamp string
	flags          int
	member         ?GuildMember
}

// ChannelEditParams configures updates to a guild channel or thread.
pub struct ChannelEditParams {
pub mut:
	name                               ?string
	channel_type                       ?int @[json: 'type']
	position                           ?int
	topic                              ?string
	nsfw                               ?bool
	rate_limit_per_user                ?int
	bitrate                            ?int
	user_limit                         ?int
	permission_overwrites              ?[]PermissionOverwrite
	parent_id                          ?string
	rtc_region                         ?string
	video_quality_mode                 ?int
	default_auto_archive_duration      ?int
	flags                              ?int
	available_tags                     ?[]ForumTag
	default_reaction_emoji             ?DefaultReaction
	default_thread_rate_limit_per_user ?int
	default_sort_order                 ?int
	default_forum_layout               ?int
	// Thread-specific edit fields
	archived              ?bool
	auto_archive_duration ?int
	locked                ?bool
	invitable             ?bool
	applied_tags          ?[]string
}

// PermissionOverwrite defines allow and deny permission bitfields for a role or member on a channel.
pub struct PermissionOverwrite {
pub mut:
	id             string
	overwrite_type int @[json: 'type'] // 0 for a role, 1 for a member
	allow          ?string
	deny           ?string
}

// EditChannelPermissionsParams configures permission overwrite updates for a role or member.
pub struct EditChannelPermissionsParams {
pub mut:
	allow          ?string
	deny           ?string
	overwrite_type int @[json: 'type'] // 0 for a role, 1 for a member
}

// DefaultReaction specifies the default reaction emoji for new forum or media posts.
pub struct DefaultReaction {
pub mut:
	emoji_id   ?string
	emoji_name ?string
}

// ForumTag defines a tag that can be applied to posts in a forum or media channel.
pub struct ForumTag {
pub mut:
	id         ?string // Omit when creating a new tag; include when updating existing tags
	name       string
	moderated  ?bool
	emoji_id   ?string
	emoji_name ?string
}

// ChannelCreateParams configures creation of a new guild channel.
pub struct ChannelCreateParams {
pub mut:
	name                               string
	channel_type                       ?int @[json: 'type']
	topic                              ?string
	bitrate                            ?int
	user_limit                         ?int
	rate_limit_per_user                ?int
	position                           ?int
	permission_overwrites              ?[]PermissionOverwrite
	parent_id                          ?string
	nsfw                               ?bool
	rtc_region                         ?string
	video_quality_mode                 ?int
	default_auto_archive_duration      ?int
	default_reaction_emoji             ?DefaultReaction
	available_tags                     ?[]ForumTag
	default_sort_order                 ?int
	default_forum_layout               ?int
	default_thread_rate_limit_per_user ?int
}

// Poll represents a Discord poll attached to a message.
pub struct Poll {
pub:
	question          PollMedia
	answers           []PollAnswer
	expiry            ?string
	allow_multiselect bool
	layout_type       int
	results           ?PollResults
}

// PollMedia represents the text and optional emoji of a poll question or answer.
pub struct PollMedia {
pub:
	text  ?string
	emoji ?Emoji
}

// PollAnswer represents a selectable answer option on a poll.
pub struct PollAnswer {
pub:
	answer_id  int
	poll_media PollMedia
}

// PollResults reports vote totals and finalization status for a poll.
pub struct PollResults {
pub:
	is_finalized  bool
	answer_counts []PollAnswerCount
}

// PollAnswerCount reports the vote count and current user's vote state for a poll answer.
pub struct PollAnswerCount {
pub:
	id       int
	count    int
	me_voted bool
}

// StickerPack represents a standard Discord sticker pack.
pub struct StickerPack {
pub:
	id               string
	stickers         []Sticker
	name             string
	sku_id           string
	cover_sticker_id ?string
	description      string
	banner_asset_id  ?string
}

// SoundboardSound represents a guild or default Discord soundboard sound.
pub struct SoundboardSound {
pub:
	name       string
	sound_id   string
	volume     f64
	emoji_id   ?string
	emoji_name ?string
	guild_id   ?string
	available  ?bool
	user       ?User
}

// StageInstance represents a live stage session in a stage channel.
pub struct StageInstance {
pub:
	id                       string
	guild_id                 string
	channel_id               string
	topic                    string
	privacy_level            int
	discoverable_disabled    bool
	guild_scheduled_event_id ?string
}

// Lobby represents a Discord Social SDK lobby and its linked channel.
pub struct Lobby {
pub:
	id             string
	application_id string
	metadata       ?map[string]string
	members        []LobbyMember
	linked_channel ?Channel
}

// LobbyMember represents a user participating in a Discord lobby.
pub struct LobbyMember {
pub:
	id       string
	metadata ?map[string]string
	flags    ?int
}

// PollAnswerVotersResult wraps the list of users who voted for a poll answer.
pub struct PollAnswerVotersResult {
pub:
	users []User
}

// IntegrationExpireBehavior enumerates actions taken when a subscriber integration expires.
pub enum IntegrationExpireBehavior {
	remove_role = 0
	kick        = 1
}

// StickerCreateParams configures creation of a new custom guild sticker.
pub struct StickerCreateParams {
pub mut:
	name        string
	tags        string
	file        []u8
	description ?string
}

// ChannelMention summarizes a channel mentioned inside a message.
pub struct ChannelMention {
pub:
	id           string
	guild_id     string
	channel_type int @[json: 'type']
	name         string
}

// Attachment represents a file attached to a Discord message.
pub struct Attachment {
pub:
	id            string
	filename      string
	title         ?string
	description   ?string
	content_type  ?string
	size          int
	url           string
	proxy_url     string
	height        ?int
	width         ?int
	ephemeral     ?bool
	duration_secs ?f64
	waveform      ?string
	flags         ?int
}

// SelectOption defines a choice inside a string select menu component.
pub struct SelectOption {
pub:
	label       string
	value       string
	description ?string
	emoji       ?Emoji
	default     ?bool
}

// SelectDefaultValue specifies a pre-selected user, role, or channel in a select menu.
pub struct SelectDefaultValue {
pub:
	id           string
	default_type string @[json: 'type']
}

// MediaGalleryItem represents a single media entry inside a media gallery component.
pub struct MediaGalleryItem {
pub:
	media       UnfurledMediaItem
	description ?string
	spoiler     ?bool
}

// UnfurledMediaItem represents a resolved media resource used by Components V2 elements.
pub struct UnfurledMediaItem {
pub:
	url          string
	proxy_url    ?string
	height       ?int
	width        ?int
	content_type ?string
}

// StickerItem represents a partial sticker reference attached to a message.
pub struct StickerItem {
pub:
	id          string
	name        string
	format_type int
}

// RoleSubscriptionData describes the subscription details for a role subscription message.
pub struct RoleSubscriptionData {
pub:
	role_subscription_listing_id string
	tier_name                    string
	total_months_subscribed      int
	is_renewal                   bool
}

// ResolvedData holds resolved entity maps referenced by interaction options or messages.
pub struct ResolvedData {
pub:
	users       ?map[string]User
	members     ?map[string]GuildMember
	roles       ?map[string]Role
	channels    ?map[string]Channel
	messages    ?map[string]Message
	attachments ?map[string]Attachment
}

// Reaction represents an emoji reaction summary on a message.
pub struct Reaction {
pub:
	count         int
	count_details ReactionCountDetails
	me            bool
	me_burst      bool
	emoji         Emoji
	burst_colors  []string
}

// ReactionCountDetails breaks down normal and super (burst) reaction counts.
pub struct ReactionCountDetails {
pub:
	burst  int
	normal int
}
