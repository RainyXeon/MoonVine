module discord

import net.http
import json2
import net.urllib
import libs.lru_cache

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

pub fn (mut g Guild) upsert_role(role Role) {
	for i, existing in g.roles {
		if existing.id == role.id {
			g.roles[i] = role
			return
		}
	}
	g.roles << role
}

pub fn (mut g Guild) remove_role(role_id string) {
	g.roles = g.roles.filter(it.id != role_id)
}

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

@[params]
pub struct UpdateVoiceStateParams {
pub:
	channel_id ?string // none = disconnect from voice
	self_mute  bool
	self_deaf  bool
}

struct GatewayVoiceStateUpdateOp {
	op int = 4
	d  struct {
		guild_id   string
		channel_id ?string
		self_mute  bool
		self_deaf  bool
	}
}

pub fn (g &Guild) set_voice_state(params UpdateVoiceStateParams) ! {
	mut client := g.client or {
		return error('discord: guild ${g.id} has no attached client')
	}
	ch_json := if cid := params.channel_id { '"${cid}"' } else { 'null' }
	payload := '{"op":4,"d":{"guild_id":"${g.id}","channel_id":${ch_json},"self_mute":${params.self_mute},"self_deaf":${params.self_deaf}}}'
	client.gateway.write_ws(mut client.ws, payload)!
}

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

pub fn (g &Guild) user_voice_channel_id(user_id string) ?string {
	states := g.voice_states or { return none }
	for vs in states {
		if vs.user_id == user_id {
			return vs.channel_id
		}
	}
	return none
}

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

pub fn (g &Guild) leave() ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.users.leave_guild(g.id)!
}

pub fn (g &Guild) fetch_channels() ![]Channel {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.fetch_channels(g.id)
}

pub fn (g &Guild) create_channel(params ChannelCreateParams, reason ?string) !Channel {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.create_channel(g.id, params, reason)
}

pub fn (g &Guild) fetch_roles() ![]Role {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.fetch_roles(g.id)
}

pub fn (g &Guild) fetch_member(user_id string) !GuildMember {
	c := g.client or { return error('Guild is not bound to a Client') }
	return c.guilds.fetch_member(g.id, user_id)
}

pub fn (g &Guild) kick(user_id string, reason ?string) ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.guilds.remove_member(g.id, user_id, reason)!
}

pub fn (g &Guild) ban(user_id string, delete_message_seconds ?int, reason ?string) ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.guilds.create_ban(g.id, user_id, delete_message_seconds, reason)!
}

pub fn (g &Guild) unban(user_id string, reason ?string) ! {
	c := g.client or { return error('Guild is not bound to a Client') }
	c.guilds.remove_ban(g.id, user_id, reason)!
}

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

pub struct WelcomeScreen {
pub:
	description      ?string
	welcome_channels []WelcomeScreenChannel
}

pub struct WelcomeScreenChannel {
pub:
	channel_id  string
	description string
	emoji_id    ?string
	emoji_name  ?string
}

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

pub struct IncidentsData {
pub:
	invites_disabled_until ?string
	dms_disabled_until     ?string
	dm_spam_detected_at    ?string
	raid_detected_at       ?string
}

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

pub struct IntegrationAccount {
pub:
	id   string
	name string
}

pub struct IntegrationApplication {
pub:
	id          string
	name        string
	icon        ?string
	description string
	bot         ?User
}

pub struct GuildWidgetSettings {
pub:
	enabled    bool
	channel_id ?string
}

pub struct GuildVanityURL {
pub:
	code ?string
	uses int
}

pub struct GuildWelcomeScreen {
pub:
	enabled          bool
	description      ?string
	welcome_channels []WelcomeScreenChannel
}

pub struct GuildOnboarding {
pub:
	guild_id            string
	prompts             []OnboardingPrompt
	default_channel_ids []string
	enabled             bool
	mode                int
}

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

pub struct GuildBan {
pub:
	reason ?string
	user   User
}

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

pub struct CreateStageInstanceParams {
pub mut:
	channel_id               string
	topic                    string
	privacy_level            ?int
	send_start_notification  ?bool
	guild_scheduled_event_id ?string
}

pub struct ModifyStageInstanceParams {
pub mut:
	topic         ?string
	privacy_level ?int
}

pub struct ModifyChannelPositionParams {
pub mut:
	id               string
	position         ?int
	lock_permissions ?bool
	parent_id        ?string
}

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

pub struct GuildScheduledEventEntityMetadata {
pub:
	location ?string
}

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

pub struct GuildScheduledEventRecurrenceRuleNWeekday {
pub:
	n   int
	day int
}

pub struct VoiceRegion {
pub:
	id         string
	name       string
	optimal    bool
	deprecated bool
	custom     bool
}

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

pub struct ScheduledEventUser {
pub:
	guild_scheduled_event_id string
	user_id                  ?string
	user                     User
	member                   ?GuildMember
}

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

@[heap]
pub struct GuildClient {
pub:
	endpoint string = '/guilds'
pub mut:
	bc           &Client
	cache        lru_cache.Cache[string, Guild]       = lru_cache.Cache[string, Guild]{ max_entries: lru_cache.unlimited_cache_entries }
	member_cache lru_cache.Cache[string, GuildMember] = lru_cache.Cache[string, GuildMember]{ max_entries: 5_000 }
	me_members   lru_cache.Cache[string, GuildMember] = lru_cache.Cache[string, GuildMember]{ max_entries: 5_000 }
}

pub fn new_guild_client(bc &Client) &GuildClient {
	return &GuildClient{
		bc: bc
	}
}

pub fn (mut gc GuildClient) upsert_member(guild_id string, member GuildMember) {
	user := member.user or { return }
	gc.bc.users.upsert(user)

	if me := gc.bc.users.me.get_cached() {
		if user.id == me.id {
			gc.me_members.set(guild_id, member)
			return
		}
	}
	gc.member_cache.set('${guild_id}:${user.id}', member)
}

pub fn (mut gc GuildClient) delete_member(guild_id string, user_id string) {
	gc.member_cache.delete('${guild_id}:${user_id}')
	gc.me_members.delete(guild_id)
}

pub fn (mut gc GuildClient) delete_members_by_guild(guild_id string) {
	gc.me_members.delete(guild_id)
	prefix := '${guild_id}:'
	gc.member_cache.mutex.@lock()
	defer {
		gc.member_cache.mutex.unlock()
	}
	mut to_delete := []string{}
	for key, _ in gc.member_cache.data {
		if key.starts_with(prefix) {
			to_delete << key
		}
	}
	for key in to_delete {
		gc.member_cache.data.delete(key)
	}
}

pub fn (mut this GuildClient) get(guild_id string) ?Guild {
	if mut guild := this.cache.get(guild_id) {
		guild.bind(this.bc)
		return guild
	}
	return none
}

pub fn (mut this GuildClient) fetch(guild_id string) !Guild {
	if mut cached := this.cache.get(guild_id) {
		cached.bind(this.bc)
		return cached
	}
	return this.fetch_force(guild_id)
}

pub fn (mut this GuildClient) fetch_force(guild_id string) !Guild {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}', http.FetchConfig{})!
	mut guild := decode_response[Guild](res)!
	if existing := this.cache.get(guild.id) {
		guild.merge_cached_state(existing)
	}
	guild.bind(this.bc)
	this.cache.set(guild.id, guild)
	return guild
}

pub fn (this &GuildClient) fetch_preview(guild_id string) !GuildPreview {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/preview', http.FetchConfig{})!
	return decode_response[GuildPreview](res)
}

pub fn (mut this GuildClient) fetch_channels(guild_id string) ![]Channel {
	if cached := this.get(guild_id) {
		chs := cached.channels()
		if chs.len > 0 {
			return chs
		}
	}
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/channels', http.FetchConfig{})!
	mut chs := decode_response_list[Channel](res)!
	for mut ch in chs {
		ch.guild_id = guild_id
		ch.client = this.bc
		this.bc.channels.cache.set(ch.id, ch)
	}
	return chs
}

pub fn (mut this GuildClient) fetch_roles(guild_id string) ![]Role {
	if cached := this.get(guild_id) {
		if cached.roles.len > 0 {
			return cached.roles
		}
	}
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/roles', http.FetchConfig{})!
	roles := decode_response_list[Role](res)!
	if mut guild := this.cache.get(guild_id) {
		guild.roles = roles
		this.cache.set(guild_id, guild)
	}
	return roles
}

pub fn (mut this GuildClient) fetch_role(guild_id string, role_id string) !Role {
	if cached := this.get(guild_id) {
		for role in cached.roles {
			if role.id == role_id {
				return role
			}
		}
	}
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/roles/${role_id}', http.FetchConfig{})!
	role := decode_response[Role](res)!
	if mut guild := this.cache.get(guild_id) {
		guild.upsert_role(role)
		this.cache.set(guild_id, guild)
	}
	return role
}

pub fn (this &GuildClient) fetch_audit_log(guild_id string, params AuditLogQueryParams) !AuditLog {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/audit-logs${params.query()}', http.FetchConfig{})!
	return decode_response[AuditLog](res)
}

// fetch_scheduled_events lists a guild's scheduled events.
pub fn (this &GuildClient) fetch_scheduled_events(guild_id string, with_user_count bool) ![]GuildScheduledEvent {
	query := if with_user_count { '?with_user_count=true' } else { '' }
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/scheduled-events${query}', http.FetchConfig{})!
	return decode_response_list[GuildScheduledEvent](res)
}

// create_scheduled_event creates a scheduled event in a guild.
pub fn (this &GuildClient) create_scheduled_event(guild_id string, params CreateScheduledEventParams) !GuildScheduledEvent {
	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/scheduled-events', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[GuildScheduledEvent](res)
}

// fetch_scheduled_event retrieves one scheduled event.
pub fn (this &GuildClient) fetch_scheduled_event(guild_id string, event_id string) !GuildScheduledEvent {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}', http.FetchConfig{})!
	return decode_response[GuildScheduledEvent](res)
}

pub fn (this &GuildClient) fetch_soundboard_sounds(guild_id string) ![]SoundboardSound {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/soundboard-sounds', http.FetchConfig{})!
	return decode_response_list[SoundboardSound](res)
}

pub fn (this &GuildClient) fetch_soundboard_sound(guild_id string, sound_id string) !SoundboardSound {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/soundboard-sounds/${sound_id}', http.FetchConfig{})!
	return decode_response[SoundboardSound](res)
}

pub fn (this &GuildClient) fetch_stage_instance(channel_id string) !StageInstance {
	res := this.bc.raw_request(.get, '/stage-instances/${channel_id}', http.FetchConfig{})!
	return decode_response[StageInstance](res)
}

pub fn (this &GuildClient) create_stage_instance(data CreateStageInstanceParams) !StageInstance {
	res := this.bc.raw_request(.post, '/stage-instances', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[StageInstance](res)
}

pub fn (this &GuildClient) edit_stage_instance(channel_id string, data ModifyStageInstanceParams) !StageInstance {
	res := this.bc.raw_request(.patch, '/stage-instances/${channel_id}', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[StageInstance](res)
}

pub fn (this &GuildClient) delete_stage_instance(channel_id string) ! {
	res := this.bc.raw_request(.delete, '/stage-instances/${channel_id}', http.FetchConfig{})!
	check_response(res)!
}

pub fn (mut this GuildClient) fetch_member(guild_id string, user_id string) !GuildMember {
	if me_member := this.me_members.get(guild_id) {
		if u := me_member.user {
			if u.id == user_id {
				return me_member
			}
		}
	}
	if cached := this.member_cache.get('${guild_id}:${user_id}') {
		return cached
	}
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{})!
	mut member := decode_response[GuildMember](res)!
	member.guild_id = guild_id
	this.upsert_member(guild_id, member)
	return member
}

pub fn (this &GuildClient) fetch_bans(guild_id string, before ?string, after ?string, limit ?int) ![]GuildBan {
	mut pairs := []string{}
	if value := before {
		pairs << 'before=${urllib.query_escape(value)}'
	}
	if value := after {
		pairs << 'after=${urllib.query_escape(value)}'
	}
	if value := limit {
		pairs << 'limit=${value}'
	}
	query := if pairs.len > 0 { '?${pairs.join('&')}' } else { '' }
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/bans${query}', http.FetchConfig{})!
	return decode_response_list[GuildBan](res)
}

pub fn (this &GuildClient) fetch_webhooks(guild_id string) ![]Webhook {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/webhooks', http.FetchConfig{})!
	return decode_response_list[Webhook](res)
}

pub fn (this &GuildClient) fetch_invites(guild_id string) ![]Invite {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/invites', http.FetchConfig{})!
	return decode_response_list[Invite](res)
}

pub fn (this &GuildClient) create_role(guild_id string, params RoleCreateParams, reason ?string) !Role {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/roles', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	role := decode_response[Role](res)!
	if mut existing := this.cache.get(guild_id) {
		existing.bind(this.bc)
		existing.upsert_role(role)
		this.cache.set(guild_id, existing)
	}
	return role
}

pub fn (this &GuildClient) delete_role(guild_id string, role_id string, reason ?string) ! {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/roles/${role_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
	if mut existing := this.cache.get(guild_id) {
		existing.bind(this.bc)
		existing.remove_role(role_id)
		this.cache.set(guild_id, existing)
	}
}

pub fn (this &GuildClient) fetch_templates(guild_id string) ![]GuildTemplate {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/templates', http.FetchConfig{})!
	return decode_response_list[GuildTemplate](res)
}

pub fn (this &GuildClient) create_template(guild_id string, name string, description ?string) !GuildTemplate {
	mut data := {
		'name': name
	}
	if value := description {
		data['description'] = value
	}
	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/templates', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[GuildTemplate](res)
}

pub fn (this &GuildClient) edit_member(guild_id string, user_id string, params GuildMemberEditParams) !GuildMember {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{
		data: json2.encode(params)
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

pub fn (this &GuildClient) edit_current_member(guild_id string, params GuildMemberEditParams) !GuildMember {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/@me', http.FetchConfig{
		data: json2.encode(params)
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

pub fn (this &GuildClient) modify_member(guild_id string, user_id string, params GuildMemberModifyParams, reason ?string) !GuildMember {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

pub fn (this &GuildClient) remove_member(guild_id string, user_id string, reason ?string) ! {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
	this.delete_member(guild_id, user_id)
}

pub fn (this &GuildClient) fetch_ban(guild_id string, user_id string) !GuildBan {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/bans/${user_id}', http.FetchConfig{})!
	return decode_response[GuildBan](res)
}

pub fn (this &GuildClient) create_ban(guild_id string, user_id string, delete_message_seconds ?int, reason ?string) ! {
	mut pairs := []string{}
	if seconds := delete_message_seconds {
		pairs << 'delete_message_seconds=${seconds}'
	}
	query := if pairs.len > 0 { '?${pairs.join('&')}' } else { '' }
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.put, '${this.endpoint}/${guild_id}/bans/${user_id}${query}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

pub fn (this &GuildClient) delete_ban(guild_id string, user_id string, reason ?string) ! {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/bans/${user_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

pub fn (this &GuildClient) delete_scheduled_event(guild_id string, event_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}', http.FetchConfig{})!
	check_response(res)!
}

pub fn (this &GuildClient) edit_scheduled_event(guild_id string, event_id string, params ModifyScheduledEventParams) !GuildScheduledEvent {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[GuildScheduledEvent](res)
}

pub fn (this &GuildClient) fetch_scheduled_event_users(guild_id string, event_id string, before ?string, after ?string, limit ?int, with_member bool) ![]ScheduledEventUser {
	mut pairs := []string{}
	if value := before {
		pairs << 'before=${urllib.query_escape(value)}'
	}
	if value := after {
		pairs << 'after=${urllib.query_escape(value)}'
	}
	if value := limit {
		pairs << 'limit=${value}'
	}
	if with_member {
		pairs << 'with_member=true'
	}
	query := if pairs.len > 0 { '?${pairs.join('&')}' } else { '' }
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}/users${query}', http.FetchConfig{})!
	return decode_response_list[ScheduledEventUser](res)
}

pub fn (this &GuildClient) fetch_stickers(guild_id string) ![]Sticker {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/stickers', http.FetchConfig{})!
	return decode_response_list[Sticker](res)
}

pub fn (this &GuildClient) fetch_sticker(guild_id string, sticker_id string) !Sticker {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/stickers/${sticker_id}', http.FetchConfig{})!
	return decode_response[Sticker](res)
}

pub fn (this &GuildClient) fetch_template_by_code(code string) !GuildTemplate {
	res := this.bc.raw_request(.get, '/guilds/templates/${code}', http.FetchConfig{})!
	return decode_response[GuildTemplate](res)
}

pub fn (this &GuildClient) create_template_from_guild(guild_id string, name string, description ?string) !GuildTemplate {
	mut data := {
		'name': name
	}
	if value := description {
		data['description'] = value
	}
	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/templates', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[GuildTemplate](res)
}

pub fn (mut this GuildClient) edit(guild_id string, params GuildEditParams, reason ?string) !Guild {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	mut guild := decode_response[Guild](res)!
	if existing := this.cache.get(guild.id) {
		guild.merge_cached_state(existing)
	}
	guild.bind(this.bc)
	this.cache.set(guild.id, guild)
	return guild
}

pub fn (mut this GuildClient) delete(guild_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}', http.FetchConfig{})!
	check_response(res)!
	this.cache.delete(guild_id)
	this.bc.channels.delete_by_guild(guild_id)
	this.delete_members_by_guild(guild_id)
}

pub fn (this &GuildClient) edit_role(guild_id string, role_id string, params RoleEditParams, reason ?string) !Role {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/roles/${role_id}', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	role := decode_response[Role](res)!
	if mut existing := this.cache.get(guild_id) {
		existing.bind(this.bc)
		existing.upsert_role(role)
		this.cache.set(guild_id, existing)
	}
	return role
}

pub fn (mut this GuildClient) create_channel(guild_id string, params ChannelCreateParams, reason ?string) !Channel {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/channels', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	mut ch := decode_response[Channel](res)!
	ch.guild_id = guild_id
	ch.client = this.bc
	this.bc.channels.cache.set(ch.id, ch)
	return ch
}

pub fn (this &GuildClient) reorder_channels(guild_id string, positions []ModifyChannelPositionParams) ! {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/channels', http.FetchConfig{
		data: json2.encode(positions)
	})!
	check_response(res)!
}

pub fn (this &GuildClient) edit_template(guild_id string, template_code string, name ?string, description ?string) !GuildTemplate {
	mut data := map[string]string{}
	if value := name {
		data['name'] = value
	}
	if value := description {
		data['description'] = value
	}
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/templates/${template_code}', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[GuildTemplate](res)
}

pub fn (this &GuildClient) delete_template(guild_id string, template_code string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/templates/${template_code}', http.FetchConfig{})!
	check_response(res)!
}

pub fn (this &GuildClient) sync_template(guild_id string, template_code string) !GuildTemplate {
	res := this.bc.raw_request(.put, '${this.endpoint}/${guild_id}/templates/${template_code}', http.FetchConfig{})!
	return decode_response[GuildTemplate](res)
}

pub fn (mut this GuildClient) fetch_current_member(guild_id string) !GuildMember {
	if cached := this.me_members.get(guild_id) {
		return cached
	}
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/members/@me', http.FetchConfig{})!
	mut member := decode_response[GuildMember](res)!
	member.guild_id = guild_id
	this.upsert_member(guild_id, member)
	return member
}

pub fn (this &GuildClient) add_member_role(guild_id string, user_id string, role_id string, reason ?string) ! {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.put, '${this.endpoint}/${guild_id}/members/${user_id}/roles/${role_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

pub fn (this &GuildClient) remove_member_role(guild_id string, user_id string, role_id string, reason ?string) ! {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/members/${user_id}/roles/${role_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

pub fn (this &GuildClient) fetch_widget(guild_id string) !GuildWidgetSettings {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/widget', http.FetchConfig{})!
	return decode_response[GuildWidgetSettings](res)
}

pub fn (this &GuildClient) edit_widget(guild_id string, settings GuildWidgetSettings) !GuildWidgetSettings {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/widget', http.FetchConfig{
		data: json2.encode(settings)
	})!
	return decode_response[GuildWidgetSettings](res)
}

pub fn (this &GuildClient) fetch_vanity_url(guild_id string) !GuildVanityURL {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/vanity-url', http.FetchConfig{})!
	return decode_response[GuildVanityURL](res)
}

pub fn (this &GuildClient) fetch_onboarding(guild_id string) !GuildOnboarding {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/onboarding', http.FetchConfig{})!
	return decode_response[GuildOnboarding](res)
}

pub fn (this &GuildClient) fetch_voice_regions(guild_id string) ![]VoiceRegion {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/regions', http.FetchConfig{})!
	return decode_response_list[VoiceRegion](res)
}

pub fn (this &GuildClient) fetch_current_guilds() ![]Guild {
	if !this.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	res := this.bc.raw_request(.get, '/users/@me/guilds', http.FetchConfig{})!
	return decode_response_list[Guild](res)
}

pub fn (this &GuildClient) leave(guild_id string) ! {
	if !this.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	res := this.bc.raw_request(.delete, '/users/@me/guilds/${guild_id}', http.FetchConfig{})!
	check_response(res)!
}

pub fn (this &GuildClient) join(guild_id string) ! {
	if !this.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	res := this.bc.raw_request(.put, '/users/@me/guilds/${guild_id}', http.FetchConfig{})!
	check_response(res)!
}

pub fn (this &GuildClient) edit_current_nick(guild_id string, nick string, reason ?string) !GuildMember {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/@me/nick', http.FetchConfig{
		header: header
		data:   json2.encode({
			'nick': nick
		})
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

pub fn (this &GuildClient) remove_ban(guild_id string, user_id string, reason ?string) ! {
	mut header := http.new_header()
	if value := reason {
		header.add_custom('X-Audit-Log-Reason', urllib.query_escape(value))!
	}
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/bans/${user_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

pub fn (this &GuildClient) fetch_invite(code string) !Invite {
	res := this.bc.raw_request(.get, '/invites/${urllib.path_escape(code)}', http.FetchConfig{})!
	return decode_response[Invite](res)
}

pub fn (this &GuildClient) fetch_audit_log_entries(guild_id string, params AuditLogQueryParams) !AuditLog {
	return this.fetch_audit_log(guild_id, params)
}
