module core

// WelcomeScreen describes a guild's welcome screen description and featured channels.
pub struct WelcomeScreen {
pub:
	description      ?string
	welcome_channels []WelcomeScreenChannel
}

// WelcomeScreenChannel describes a channel listed on a guild welcome screen.
pub struct WelcomeScreenChannel {
pub:
	channel_id  string
	description string
	emoji_id    ?string
	emoji_name  ?string
}

// Sticker represents a standard or custom guild sticker.
pub struct Sticker {
pub:
	id           string
	pack_id      ?string
	name         string
	description  ?string
	tags         string
	sticker_type int @[json: 'type']
	format_type  int
	available    ?bool
	guild_id     ?string
	user         ?User
	sort_value   ?int
}

// IncidentsData tracks active raid, spam, or paused-invite incident timestamps for a guild.
pub struct IncidentsData {
pub:
	invites_disabled_until ?string
	dms_disabled_until     ?string
	dm_spam_detected_at    ?string
	raid_detected_at       ?string
}

// Integration represents an external app, bot, or service integration installed in a guild.
pub struct Integration {
pub:
	id                  string
	name                string
	integration_type    string @[json: 'type']
	enabled             bool
	syncing             ?bool
	role_id             ?string
	enable_emoticons    ?bool
	expire_behavior     ?int
	expire_grace_period ?int
	user                ?User
	account             IntegrationAccount
	synced_at           ?string
	subscriber_count    ?int
	revoked             ?bool
	application         ?IntegrationApplication
	scopes              ?[]string
}

// IntegrationAccount identifies the external account backing a guild integration.
pub struct IntegrationAccount {
pub:
	id   string
	name string
}

// IntegrationApplication summarizes the Discord application associated with an integration.
pub struct IntegrationApplication {
pub:
	id          string
	name        string
	icon        ?string
	description string
	bot         ?User
}

// GuildWidgetSettings holds the enabled state and target channel for a guild widget.
pub struct GuildWidgetSettings {
pub:
	enabled    bool
	channel_id ?string
}

// GuildVanityURL holds a guild's vanity invite code and usage count.
pub struct GuildVanityURL {
pub:
	code ?string
	uses int
}

// GuildWelcomeScreen represents the configurable welcome screen returned by the guild endpoint.
pub struct GuildWelcomeScreen {
pub:
	enabled          bool
	description      ?string
	welcome_channels []WelcomeScreenChannel
}

// GuildOnboarding describes a guild's onboarding configuration, prompts, and default channels.
pub struct GuildOnboarding {
pub:
	guild_id            string
	prompts             []OnboardingPrompt
	default_channel_ids []string
	enabled             bool
	mode                int
}

// OnboardingPrompt defines a single question presented during guild onboarding.
pub struct OnboardingPrompt {
pub:
	id            string
	prompt_type   int @[json: 'type']
	options       []OnboardingPromptOption
	title         string
	single_select bool
	required      bool
	in_onboarding bool
}

// OnboardingPromptOption defines a selectable answer within an onboarding prompt.
pub struct OnboardingPromptOption {
pub:
	id             string
	channel_ids    []string
	role_ids       []string
	emoji          ?Emoji
	emoji_id       ?string
	emoji_name     ?string
	emoji_animated ?bool
	title          string
	description    ?string
}

// GuildScheduledEvent represents a scheduled event hosted in a guild.
pub struct GuildScheduledEvent {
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
	recurrence_rule      ?GuildScheduledEventRecurrenceRule
}

// GuildTemplate represents a shareable template snapshot of a guild.
pub struct GuildTemplate {
pub:
	code                    string
	name                    string
	description             ?string
	usage_count             int
	creator_id              string
	creator                 User
	created_at              string
	updated_at              string
	source_guild_id         string
	serialized_source_guild GuildTemplateSnapshot
	is_dirty                ?bool
}

// GuildTemplateSnapshot holds the serialized guild settings, roles, and channels in a template.
pub struct GuildTemplateSnapshot {
pub:
	name                          string
	description                   ?string
	region                        ?string
	verification_level            int
	default_message_notifications int
	explicit_content_filter       int
	preferred_locale              string
	afk_timeout                   int
	roles                         []Role
	channels                      []Channel
	afk_channel_id                ?string
	system_channel_id             ?string
	system_channel_flags          int
}

// GuildMember represents a user's membership and profile overrides within a guild.
pub struct GuildMember {
pub mut:
	user                         ?User
	nick                         ?string
	avatar                       ?string
	banner                       ?string
	guild_id                     ?string
	roles                        []string
	joined_at                    string
	premium_since                ?string
	deaf                         bool
	mute                         bool
	flags                        int
	pending                      ?bool
	permissions                  ?string
	communication_disabled_until ?string
	avatar_decoration_data       ?AvatarDecorationData
}

// GuildBan represents a banned user entry and optional ban reason in a guild.
pub struct GuildBan {
pub:
	reason ?string
	user   User
}

// GuildMemberEditParams configures updates to a guild member.
pub struct GuildMemberEditParams {
pub mut:
	nick                         ?string
	roles                        ?[]string
	mute                         ?bool
	deaf                         ?bool
	channel_id                   ?string
	communication_disabled_until ?string
	flags                        ?int
}

// GuildEditParams configures updates to guild settings.
pub struct GuildEditParams {
pub mut:
	name                          ?string
	verification_level            ?int
	default_message_notifications ?int
	explicit_content_filter       ?int
	afk_channel_id                ?string
	afk_timeout                   ?int
	icon                          ?string
	owner_id                      ?string
	splash                        ?string
	discovery_splash              ?string
	banner                        ?string
	system_channel_id             ?string
	system_channel_flags          ?int
	rules_channel_id              ?string
	public_updates_channel_id     ?string
	preferred_locale              ?string
	features                      ?[]string
	description                   ?string
	premium_progress_bar_enabled  ?bool
	safety_alerts_channel_id      ?string
}

// ModifyScheduledEventParams configures updates to an existing guild scheduled event.
pub struct ModifyScheduledEventParams {
pub mut:
	channel_id           ?string
	entity_metadata      ?GuildScheduledEventEntityMetadata
	name                 ?string
	privacy_level        ?int
	scheduled_start_time ?string
	scheduled_end_time   ?string
	description          ?string
	entity_type          ?int
	status               ?int
	image                ?string
	recurrence_rule      ?GuildScheduledEventRecurrenceRule
}

// CreateStageInstanceParams configures creation of a live stage instance.
pub struct CreateStageInstanceParams {
pub mut:
	channel_id               string
	topic                    string
	privacy_level            ?int
	send_start_notification  ?bool
	guild_scheduled_event_id ?string
}

// ModifyStageInstanceParams configures updates to an existing stage instance.
pub struct ModifyStageInstanceParams {
pub mut:
	topic         ?string
	privacy_level ?int
}

// ModifyChannelPositionParams specifies position or parent category updates for a guild channel.
pub struct ModifyChannelPositionParams {
pub mut:
	id               string
	position         ?int
	lock_permissions ?bool
	parent_id        ?string
}

// GuildPreview represents the public summary of a discoverable or previewable guild.
pub struct GuildPreview {
pub:
	id                         string
	name                       string
	icon                       ?string
	splash                     ?string
	discovery_splash           ?string
	emojis                     []Emoji
	features                   []string
	approximate_member_count   int
	approximate_presence_count int
	description                ?string
	stickers                   []Sticker
}

// GuildScheduledEventEntityMetadata holds extra metadata such as an external event location.
pub struct GuildScheduledEventEntityMetadata {
pub:
	location ?string
}

// GuildScheduledEventRecurrenceRule defines repeat scheduling rules for a scheduled event.
pub struct GuildScheduledEventRecurrenceRule {
pub:
	start        string
	end          ?string
	frequency    int
	interval     int
	by_weekday   ?[]int
	by_n_weekday ?[]GuildScheduledEventRecurrenceRuleNWeekday
	by_month     ?[]int
	by_month_day ?[]int
	by_year_day  ?[]int
	count        ?int
}

// GuildScheduledEventRecurrenceRuleNWeekday specifies an nth weekday occurrence in a recurrence rule.
pub struct GuildScheduledEventRecurrenceRuleNWeekday {
pub:
	n   int
	day int
}

// VoiceRegion describes a Discord RTC voice server region.
pub struct VoiceRegion {
pub:
	id         string
	name       string
	optimal    bool
	deprecated bool
	custom     bool
}

// CreateScheduledEventParams configures creation of a new guild scheduled event.
pub struct CreateScheduledEventParams {
pub mut:
	channel_id           ?string
	entity_metadata      ?GuildScheduledEventEntityMetadata
	name                 string
	privacy_level        int
	scheduled_start_time string
	scheduled_end_time   ?string
	description          ?string
	entity_type          int
	image                ?string
	recurrence_rule      ?GuildScheduledEventRecurrenceRule
}

// ScheduledEventUser represents a user subscribed to a guild scheduled event.
pub struct ScheduledEventUser {
pub:
	guild_scheduled_event_id string
	user_id                  ?string
	user                     User
	member                   ?GuildMember
}

// GuildMemberModifyParams configures PATCH updates to a guild member's profile or moderation state.
pub struct GuildMemberModifyParams {
pub mut:
	nick                         ?string
	roles                        ?[]string
	mute                         ?bool
	deaf                         ?bool
	channel_id                   ?string
	communication_disabled_until ?string
	flags                        ?int
}
