module core

import json2
import libs.lru_cache
import net.http
import net.urllib

// GuildClient manages guild caches and REST operations for guilds, members, roles, bans, events, and templates.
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

// new_guild_client constructs a GuildClient attached to bc.
pub fn new_guild_client(bc &Client) &GuildClient {
	return &GuildClient{
		bc: bc
	}
}

// upsert_member caches member and its embedded user under guild_id.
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

// delete_member evicts user_id from the member caches for guild_id.
pub fn (mut gc GuildClient) delete_member(guild_id string, user_id string) {
	gc.member_cache.delete('${guild_id}:${user_id}')
	gc.me_members.delete(guild_id)
}

// delete_members_by_guild evicts all cached members associated with guild_id.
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

// get returns a cached guild bound to the client, if present.
pub fn (mut this GuildClient) get(guild_id string) ?Guild {
	if mut guild := this.cache.get(guild_id) {
		guild.bind(this.bc)
		return guild
	}
	return none
}

// fetch returns a cached guild if available, otherwise fetches it from Discord.
pub fn (mut this GuildClient) fetch(guild_id string) !Guild {
	if mut cached := this.cache.get(guild_id) {
		cached.bind(this.bc)
		return cached
	}
	return this.fetch_force(guild_id)
}

// fetch_force fetches a guild from Discord, merges gateway-only cached state, and updates the cache.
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

// fetch_preview retrieves a public guild preview by guild ID.
pub fn (this &GuildClient) fetch_preview(guild_id string) !GuildPreview {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/preview', http.FetchConfig{})!
	return decode_response[GuildPreview](res)
}

// edit modifies a guild's settings and updates the cached guild state.
pub fn (mut this GuildClient) edit(guild_id string, params GuildEditParams, reason ?string) !Guild {
	header := audit_reason_header(reason)!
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

// delete deletes a guild owned by the current account and evicts its cached state.
pub fn (mut this GuildClient) delete(guild_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}', http.FetchConfig{})!
	check_response(res)!
	this.cache.delete(guild_id)
	this.bc.channels.delete_by_guild(guild_id)
	this.delete_members_by_guild(guild_id)
}

// fetch_channels returns cached guild channels if present, otherwise fetches and caches them.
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

// create_channel creates a channel in guild_id and stores it in the channel cache.
pub fn (mut this GuildClient) create_channel(guild_id string, params ChannelCreateParams, reason ?string) !Channel {
	header := audit_reason_header(reason)!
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

// reorder_channels updates channel positions and optional parent/permission sync settings.
pub fn (this &GuildClient) reorder_channels(guild_id string, positions []ModifyChannelPositionParams) ! {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/channels', http.FetchConfig{
		data: json2.encode(positions)
	})!
	check_response(res)!
}

// fetch_roles returns cached roles for guild_id if present, otherwise fetches them from Discord.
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

// fetch_role retrieves a single role from cache or Discord and upserts it into the guild cache.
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

// create_role creates a role in guild_id and upserts it into the guild cache.
pub fn (this &GuildClient) create_role(guild_id string, params RoleCreateParams, reason ?string) !Role {
	header := audit_reason_header(reason)!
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

// edit_role updates an existing role in guild_id and refreshes the guild cache.
pub fn (this &GuildClient) edit_role(guild_id string, role_id string, params RoleEditParams, reason ?string) !Role {
	header := audit_reason_header(reason)!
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

// delete_role deletes a role from guild_id and removes it from the guild cache.
pub fn (this &GuildClient) delete_role(guild_id string, role_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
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

// fetch_audit_log fetches guild audit log entries matching params.
pub fn (this &GuildClient) fetch_audit_log(guild_id string, params AuditLogQueryParams) !AuditLog {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/audit-logs${params.query()}', http.FetchConfig{})!
	return decode_response[AuditLog](res)
}

// fetch_audit_log_entries is an alias for fetch_audit_log.
pub fn (this &GuildClient) fetch_audit_log_entries(guild_id string, params AuditLogQueryParams) !AuditLog {
	return this.fetch_audit_log(guild_id, params)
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

// edit_scheduled_event modifies an existing scheduled event.
pub fn (this &GuildClient) edit_scheduled_event(guild_id string, event_id string, params ModifyScheduledEventParams) !GuildScheduledEvent {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[GuildScheduledEvent](res)
}

// delete_scheduled_event deletes a scheduled event from a guild.
pub fn (this &GuildClient) delete_scheduled_event(guild_id string, event_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}', http.FetchConfig{})!
	check_response(res)!
}

// fetch_scheduled_event_users lists users subscribed to a scheduled event.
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
	query := build_query(pairs)
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/scheduled-events/${event_id}/users${query}', http.FetchConfig{})!
	return decode_response_list[ScheduledEventUser](res)
}

// fetch_soundboard_sounds lists all custom soundboard sounds for guild_id.
pub fn (this &GuildClient) fetch_soundboard_sounds(guild_id string) ![]SoundboardSound {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/soundboard-sounds', http.FetchConfig{})!
	return decode_response_list[SoundboardSound](res)
}

// fetch_soundboard_sound retrieves a single custom soundboard sound by ID.
pub fn (this &GuildClient) fetch_soundboard_sound(guild_id string, sound_id string) !SoundboardSound {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/soundboard-sounds/${sound_id}', http.FetchConfig{})!
	return decode_response[SoundboardSound](res)
}

// fetch_stage_instance retrieves the active stage instance for channel_id.
pub fn (this &GuildClient) fetch_stage_instance(channel_id string) !StageInstance {
	res := this.bc.raw_request(.get, '/stage-instances/${channel_id}', http.FetchConfig{})!
	return decode_response[StageInstance](res)
}

// create_stage_instance starts a stage instance on a stage channel.
pub fn (this &GuildClient) create_stage_instance(data CreateStageInstanceParams) !StageInstance {
	res := this.bc.raw_request(.post, '/stage-instances', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[StageInstance](res)
}

// edit_stage_instance updates the topic or privacy level of a stage instance.
pub fn (this &GuildClient) edit_stage_instance(channel_id string, data ModifyStageInstanceParams) !StageInstance {
	res := this.bc.raw_request(.patch, '/stage-instances/${channel_id}', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[StageInstance](res)
}

// delete_stage_instance ends the active stage instance on channel_id.
pub fn (this &GuildClient) delete_stage_instance(channel_id string) ! {
	res := this.bc.raw_request(.delete, '/stage-instances/${channel_id}', http.FetchConfig{})!
	check_response(res)!
}

// fetch_member returns a cached member if available, otherwise fetches and caches it from Discord.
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

// fetch_current_member returns the cached or fetched GuildMember record for the current user in guild_id.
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

// edit_member modifies attributes of a guild member and updates the cache.
pub fn (this &GuildClient) edit_member(guild_id string, user_id string, params GuildMemberEditParams) !GuildMember {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{
		data: json2.encode(params)
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

// edit_current_member modifies attributes of the current user's member record and updates the cache.
pub fn (this &GuildClient) edit_current_member(guild_id string, params GuildMemberEditParams) !GuildMember {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/@me', http.FetchConfig{
		data: json2.encode(params)
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

// edit_current_nick updates the current user's nickname in guild_id.
pub fn (this &GuildClient) edit_current_nick(guild_id string, nick string, reason ?string) !GuildMember {
	header := audit_reason_header(reason)!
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

// modify_member modifies attributes of a guild member with an optional audit log reason.
pub fn (this &GuildClient) modify_member(guild_id string, user_id string, params GuildMemberModifyParams, reason ?string) !GuildMember {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	member := decode_response[GuildMember](res)!
	this.upsert_member(guild_id, member)
	return member
}

// remove_member kicks user_id from guild_id and evicts them from cache.
pub fn (this &GuildClient) remove_member(guild_id string, user_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/members/${user_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
	this.delete_member(guild_id, user_id)
}

// add_member_role assigns role_id to user_id in guild_id.
pub fn (this &GuildClient) add_member_role(guild_id string, user_id string, role_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.put, '${this.endpoint}/${guild_id}/members/${user_id}/roles/${role_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

// remove_member_role removes role_id from user_id in guild_id.
pub fn (this &GuildClient) remove_member_role(guild_id string, user_id string, role_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/members/${user_id}/roles/${role_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

// fetch_bans lists bans for guild_id using optional pagination filters.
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
	query := build_query(pairs)
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/bans${query}', http.FetchConfig{})!
	return decode_response_list[GuildBan](res)
}

// fetch_ban retrieves the ban record for user_id in guild_id.
pub fn (this &GuildClient) fetch_ban(guild_id string, user_id string) !GuildBan {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/bans/${user_id}', http.FetchConfig{})!
	return decode_response[GuildBan](res)
}

// create_ban bans user_id from guild_id and optionally deletes recent messages.
pub fn (this &GuildClient) create_ban(guild_id string, user_id string, delete_message_seconds ?int, reason ?string) ! {
	mut pairs := []string{}
	if seconds := delete_message_seconds {
		pairs << 'delete_message_seconds=${seconds}'
	}
	query := build_query(pairs)
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.put, '${this.endpoint}/${guild_id}/bans/${user_id}${query}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

// delete_ban removes a ban for user_id in guild_id.
pub fn (this &GuildClient) delete_ban(guild_id string, user_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/bans/${user_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

// remove_ban removes a ban for user_id in guild_id.
pub fn (this &GuildClient) remove_ban(guild_id string, user_id string, reason ?string) ! {
	this.delete_ban(guild_id, user_id, reason)!
}

// fetch_webhooks lists all webhooks configured in guild_id.
pub fn (this &GuildClient) fetch_webhooks(guild_id string) ![]Webhook {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/webhooks', http.FetchConfig{})!
	return decode_response_list[Webhook](res)
}

// fetch_invites lists all invites for guild_id.
pub fn (this &GuildClient) fetch_invites(guild_id string) ![]Invite {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/invites', http.FetchConfig{})!
	return decode_response_list[Invite](res)
}

// fetch_invite retrieves an invite by its invite code.
pub fn (this &GuildClient) fetch_invite(code string) !Invite {
	res := this.bc.raw_request(.get, '/invites/${urllib.path_escape(code)}', http.FetchConfig{})!
	return decode_response[Invite](res)
}

// fetch_stickers lists all custom stickers in guild_id.
pub fn (this &GuildClient) fetch_stickers(guild_id string) ![]Sticker {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/stickers', http.FetchConfig{})!
	return decode_response_list[Sticker](res)
}

// fetch_sticker retrieves a single guild sticker by ID.
pub fn (this &GuildClient) fetch_sticker(guild_id string, sticker_id string) !Sticker {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/stickers/${sticker_id}', http.FetchConfig{})!
	return decode_response[Sticker](res)
}

// fetch_templates lists all guild templates owned by guild_id.
pub fn (this &GuildClient) fetch_templates(guild_id string) ![]GuildTemplate {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/templates', http.FetchConfig{})!
	return decode_response_list[GuildTemplate](res)
}

// fetch_template_by_code retrieves a guild template by its code.
pub fn (this &GuildClient) fetch_template_by_code(code string) !GuildTemplate {
	res := this.bc.raw_request(.get, '/guilds/templates/${code}', http.FetchConfig{})!
	return decode_response[GuildTemplate](res)
}

// create_template creates a new template snapshot from guild_id.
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

// create_template_from_guild is an alias for create_template.
pub fn (this &GuildClient) create_template_from_guild(guild_id string, name string, description ?string) !GuildTemplate {
	return this.create_template(guild_id, name, description)
}

// edit_template updates a guild template's name and/or description.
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

// delete_template deletes a template from guild_id.
pub fn (this &GuildClient) delete_template(guild_id string, template_code string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/templates/${template_code}', http.FetchConfig{})!
	check_response(res)!
}

// sync_template synchronizes a template with the current guild state.
pub fn (this &GuildClient) sync_template(guild_id string, template_code string) !GuildTemplate {
	res := this.bc.raw_request(.put, '${this.endpoint}/${guild_id}/templates/${template_code}', http.FetchConfig{})!
	return decode_response[GuildTemplate](res)
}

// fetch_widget retrieves the widget settings for guild_id.
pub fn (this &GuildClient) fetch_widget(guild_id string) !GuildWidgetSettings {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/widget', http.FetchConfig{})!
	return decode_response[GuildWidgetSettings](res)
}

// edit_widget updates the widget settings for guild_id.
pub fn (this &GuildClient) edit_widget(guild_id string, settings GuildWidgetSettings) !GuildWidgetSettings {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/widget', http.FetchConfig{
		data: json2.encode(settings)
	})!
	return decode_response[GuildWidgetSettings](res)
}

// fetch_vanity_url retrieves the vanity invite URL code and usage count for guild_id.
pub fn (this &GuildClient) fetch_vanity_url(guild_id string) !GuildVanityURL {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/vanity-url', http.FetchConfig{})!
	return decode_response[GuildVanityURL](res)
}

// fetch_onboarding retrieves the onboarding configuration for guild_id.
pub fn (this &GuildClient) fetch_onboarding(guild_id string) !GuildOnboarding {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/onboarding', http.FetchConfig{})!
	return decode_response[GuildOnboarding](res)
}

// fetch_voice_regions lists available voice regions for guild_id.
pub fn (this &GuildClient) fetch_voice_regions(guild_id string) ![]VoiceRegion {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/regions', http.FetchConfig{})!
	return decode_response_list[VoiceRegion](res)
}

// fetch_current_guilds lists guilds for the authenticated user token.
pub fn (this &GuildClient) fetch_current_guilds() ![]Guild {
	if !this.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	res := this.bc.raw_request(.get, '/users/@me/guilds', http.FetchConfig{})!
	return decode_response_list[Guild](res)
}

// leave removes the authenticated user token from guild_id.
pub fn (this &GuildClient) leave(guild_id string) ! {
	if !this.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	res := this.bc.raw_request(.delete, '/users/@me/guilds/${guild_id}', http.FetchConfig{})!
	check_response(res)!
}

// join joins guild_id using the authenticated user token.
pub fn (this &GuildClient) join(guild_id string) ! {
	if !this.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	res := this.bc.raw_request(.put, '/users/@me/guilds/${guild_id}', http.FetchConfig{})!
	check_response(res)!
}
