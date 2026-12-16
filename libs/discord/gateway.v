module discord

import x.json2
import net.http
import net.websocket
import sync
import time

pub const default_gateway_workers = 8
pub const default_gateway_queue_size = 1024

pub struct GatewayDispatch {
pub:
	op       int
	event    string
	sequence ?int
	data     json2.Any
}

pub struct GatewayHello {
pub:
	heartbeat_interval int
}

pub struct GatewayIdentify {
pub:
	token           string
	properties      GatewayIdentifyProperties @[json: 'properties']
	intents         u32
	compress        ?bool
	large_threshold ?int
}

pub struct GatewayIdentifyProperties {
pub:
	os      string
	browser string
	device  string
}

pub struct GatewayResume {
pub:
	token      string
	session_id string
	seq        int
}

pub struct GatewayPayload {
pub:
	op int
	d  json2.Any
	s  ?int
	t  ?string
}

pub struct GatewayInfo {
pub:
	url    string
	shards int
}

pub struct GatewayError {
pub:
	code    int
	message string
	fatal   bool
}

pub fn (e GatewayError) str() string {
	return if e.code != 0 {
		'Gateway error (${e.code}): ${e.message}'
	} else {
		'Gateway error: ${e.message}'
	}
}

pub enum GatewayConnectionState {
	idle
	connecting
	awaiting_hello
	identifying
	ready
	resuming
	reconnecting
	closed
}

@[heap]
pub struct GatewayClient {
pub mut:
	client              &Client
	state               GatewayConnectionState
	intents             u32
	last_sequence       int
	session_id          string
	resume_gateway_url  string
	heartbeat_interval  int
	heartbeat_tracker   HeartbeatTracker
	identify_properties GatewayIdentifyProperties
	last_presence       PresenceUpdateParams
	listener            &GatewayClientListener = unsafe { nil }
	reconnect_attempt   int
	write_mutex         sync.Mutex
	state_mutex         sync.RwMutex
}

pub fn (mut this GatewayClient) get_heartbeat_interval() int {
	this.state_mutex.rlock()
	defer {
		this.state_mutex.runlock()
	}
	return this.heartbeat_interval
}

pub fn (mut this GatewayClient) set_heartbeat_interval(interval int) {
	this.state_mutex.@lock()
	defer {
		this.state_mutex.unlock()
	}
	this.heartbeat_interval = interval
}

pub fn (mut this GatewayClient) ping() i64 {
	return this.heartbeat_tracker.get_latency()
}

pub fn (mut this GatewayClient) get_state() GatewayConnectionState {
	this.state_mutex.rlock()
	defer {
		this.state_mutex.runlock()
	}
	return this.state
}

pub fn (mut this GatewayClient) set_state(s GatewayConnectionState) {
	this.state_mutex.@lock()
	defer {
		this.state_mutex.unlock()
	}
	this.state = s
}

pub fn (mut this GatewayClient) get_sequence() int {
	this.state_mutex.rlock()
	defer {
		this.state_mutex.runlock()
	}
	return this.last_sequence
}

pub fn (mut this GatewayClient) set_sequence(seq int) {
	this.state_mutex.@lock()
	defer {
		this.state_mutex.unlock()
	}
	this.last_sequence = seq
}

pub fn (mut this GatewayClient) write_ws(mut ws websocket.Client, data string) ! {
	this.write_mutex.@lock()
	defer {
		this.write_mutex.unlock()
	}
	ws.write_string(data)!
}

pub fn new_gateway(client &Client, intents u32) &GatewayClient {
	mut gw := &GatewayClient{
		client:              client
		intents:             intents
		identify_properties: GatewayIdentifyProperties{
			os:      'linux'
			browser: 'MoonVine_Discord_Internal_SDK'
			device:  'MoonVine_Discord_Internal_SDK'
		}
	}
	gw.listener = new_gateway_listener(gw, none)
	return gw
}

pub fn (this &Client) fetch_gateway() !GatewayInfo {
	// Gateway discovery is on the startup critical path. Retry at the outer
	// reconnect loop instead of allowing HTTP's default five attempts here.
	request := http.FetchConfig{
		read_timeout:  10 * time.second
		write_timeout: 10 * time.second
		max_retries:   1
	}
	res := this.raw_request(.get, '/gateway/bot', request)!
	return decode_response[GatewayInfo](res)
}

pub fn decode_gateway_dispatch(raw string) !GatewayDispatch {
	payload := json2.decode[GatewayPayload](raw) or {
		return error('Invalid Gateway payload: ${err}')
	}
	if payload.op != 0 {
		return error('Gateway payload is not a DISPATCH event')
	}
	return GatewayDispatch{
		op:       payload.op
		event:    payload.t or { '' }
		sequence: payload.s
		data:     payload.d
	}
}

pub fn gateway_identify_payload(token string, intents u32, properties GatewayIdentifyProperties) string {
	identify := GatewayIdentify{
		token:      token
		intents:    intents
		properties: properties
	}
	return '{"op":2,"d":${json2.encode(identify)}}'
}

pub fn gateway_resume_payload(token string, session_id string, sequence int) string {
	resume := GatewayResume{
		token:      token
		session_id: session_id
		seq:        sequence
	}
	return '{"op":6,"d":${json2.encode(resume)}}'
}

pub fn gateway_heartbeat_payload(sequence ?int) string {
	return if seq := sequence {
		'{"op":1,"d":${seq}}'
	} else {
		'{"op":1,"d":null}'
	}
}

pub fn gateway_opcode(raw string) !int {
	payload := json2.decode[GatewayPayload](raw) or {
		return error('Invalid Gateway payload: ${err}')
	}
	return payload.op
}

pub fn gateway_heartbeat_interval(raw string) !int {
	payload := json2.decode[GatewayPayload](raw) or {
		return error('Invalid Gateway HELLO payload: ${err}')
	}
	if payload.op != 10 {
		return error('Gateway payload is not HELLO')
	}
	hello := json2.decode[GatewayHello](payload.d.json_str()) or {
		return error('Invalid Gateway HELLO data: ${err}')
	}
	if hello.heartbeat_interval <= 0 {
		return error('Gateway HELLO has invalid heartbeat interval')
	}
	return hello.heartbeat_interval
}

pub type GatewayDispatchHandler = fn (GatewayDispatch) !
pub type GatewayErrorHandler = fn (GatewayError)
pub type GatewayTask = fn ()

@[heap]
pub struct GatewayClientListener {
pub mut:
	gateway                &GatewayClient
	events                 GatewayEvents
	on_dispatch            ?GatewayDispatchHandler
	last_error             ?GatewayError
	dispatch_queue         chan GatewayTask
	workers_active         bool
	worker_mutex           sync.Mutex
	guild_state_mutex      sync.Mutex
	pending_startup_guilds map[string]bool
	unavailable_guilds     map[string]bool
}

fn (mut listener GatewayClientListener) track_startup_guilds(guilds []UnavailableGuild) {
	listener.guild_state_mutex.@lock()
	defer {
		listener.guild_state_mutex.unlock()
	}
	listener.pending_startup_guilds.clear()
	listener.unavailable_guilds.clear()
	for g in guilds {
		listener.pending_startup_guilds[g.id] = true
	}
}

fn (mut listener GatewayClientListener) mark_guild_unavailable(guild_id string) {
	listener.guild_state_mutex.@lock()
	defer {
		listener.guild_state_mutex.unlock()
	}
	listener.unavailable_guilds[guild_id] = true
}

fn (mut listener GatewayClientListener) clear_tracked_guild(guild_id string) {
	listener.guild_state_mutex.@lock()
	defer {
		listener.guild_state_mutex.unlock()
	}
	listener.pending_startup_guilds.delete(guild_id)
	listener.unavailable_guilds.delete(guild_id)
}

// Returns true if this GUILD_CREATE represents a genuine new guild join
// (not part of the initial READY startup flood and not recovering from an outage),
// and immediately deletes the ID from the tracking maps.
fn (mut listener GatewayClientListener) consume_new_guild(guild_id string) bool {
	listener.guild_state_mutex.@lock()
	defer {
		listener.guild_state_mutex.unlock()
	}
	if guild_id in listener.pending_startup_guilds {
		listener.pending_startup_guilds.delete(guild_id)
		return false
	}
	if guild_id in listener.unavailable_guilds {
		listener.unavailable_guilds.delete(guild_id)
		return false
	}
	return true
}

pub fn new_gateway_listener(gateway &GatewayClient, on_dispatch ?GatewayDispatchHandler) &GatewayClientListener {
	mut listener := &GatewayClientListener{
		gateway:        gateway
		on_dispatch:    on_dispatch
		dispatch_queue: chan GatewayTask{cap: default_gateway_queue_size}
	}
	listener.start_workers(default_gateway_workers)
	return listener
}

pub fn (mut listener GatewayClientListener) start_workers(worker_count int) {
	listener.worker_mutex.@lock()
	defer {
		listener.worker_mutex.unlock()
	}
	if listener.workers_active {
		return
	}
	listener.workers_active = true
	count := if worker_count > 0 { worker_count } else { default_gateway_workers }
	for _ in 0 .. count {
		spawn gateway_dispatch_worker(listener.dispatch_queue)
	}
}

fn gateway_dispatch_worker(queue chan GatewayTask) {
	for {
		task := <-queue or { break }
		task()
	}
}

pub fn (mut listener GatewayClientListener) enqueue_task(task GatewayTask) {
	select {
		listener.dispatch_queue <- task {
		}
		else {
			// Fallback if the queue is saturated so events are never silently dropped
			spawn fn [task] () {
				task()
			}()
		}
	}
}

fn (mut listener GatewayClientListener) dispatch_event[T](handlers []fn (T), payload T) {
	if handlers.len == 0 {
		return
	}
	cloned := handlers.clone()
	listener.enqueue_task(fn [cloned, payload] [T]() {
		for handler in cloned {
			handler(payload)
		}
	})
}

fn (mut listener GatewayClientListener) emit_error(err GatewayError) {
	if err.code == 1000 && listener.last_error != none {
		return
	}
	listener.last_error = err
	listener.dispatch_event(listener.events.on_error, err)
}

fn (mut listener GatewayClientListener) emit_dispatch(dispatch GatewayDispatch) ! {
	match dispatch.event {
		'READY' {
			ready := dispatch.decode[ReadyEvent]()!
			listener.gateway.session_id = ready.session_id
			listener.gateway.resume_gateway_url = ready.resume_gateway_url
			listener.gateway.set_state(.ready)
			listener.gateway.reconnect_attempt = 0
			listener.gateway.client.users.me.set_cached(ready.user)
			listener.gateway.client.users.upsert(ready.user)
			listener.track_startup_guilds(ready.guilds)
			listener.emit_debug('Session READY (session_id: ${ready.session_id}, guilds: ${ready.guilds.len})')
			listener.dispatch_event(listener.events.on_ready, ready)
		}
		'RESUMED' {
			listener.gateway.set_state(.ready)
			listener.gateway.reconnect_attempt = 0
			listener.emit_debug('Session RESUMED (seq: ${listener.gateway.get_sequence()})')
			if listener.events.on_resumed.len > 0 {
				resumed := dispatch.decode[ResumedEvent]() or { ResumedEvent{} }
				listener.dispatch_event(listener.events.on_resumed, resumed)
			}
		}
		'RATE_LIMITED' {
			if listener.events.on_rate_limited.len > 0 {
				ev := dispatch.decode[RateLimitedEvent]()!
				listener.dispatch_event(listener.events.on_rate_limited, ev)
			}
		}
		'APPLICATION_COMMAND_PERMISSIONS_UPDATE' {
			if listener.events.on_application_command_permissions_update.len > 0 {
				ev := dispatch.decode[ApplicationCommandPermissionsUpdateEvent]()!
				listener.dispatch_event(listener.events.on_application_command_permissions_update, ev)
			}
		}
		'AUTO_MODERATION_RULE_CREATE' {
			if listener.events.on_auto_moderation_rule_create.len > 0 {
				ev := dispatch.decode[AutoModerationRule]()!
				listener.dispatch_event(listener.events.on_auto_moderation_rule_create, ev)
			}
		}
		'AUTO_MODERATION_RULE_UPDATE' {
			if listener.events.on_auto_moderation_rule_update.len > 0 {
				ev := dispatch.decode[AutoModerationRule]()!
				listener.dispatch_event(listener.events.on_auto_moderation_rule_update, ev)
			}
		}
		'AUTO_MODERATION_RULE_DELETE' {
			if listener.events.on_auto_moderation_rule_delete.len > 0 {
				ev := dispatch.decode[AutoModerationRule]()!
				listener.dispatch_event(listener.events.on_auto_moderation_rule_delete, ev)
			}
		}
		'AUTO_MODERATION_ACTION_EXECUTION' {
			if listener.events.on_auto_moderation_action_execution.len > 0 {
				ev := dispatch.decode[AutoModerationActionExecutionEvent]()!
				listener.dispatch_event(listener.events.on_auto_moderation_action_execution, ev)
			}
		}
		'CHANNEL_CREATE', 'CHANNEL_UPDATE' {
			mut ch := dispatch.decode[Channel]()!
			ch.client = listener.gateway.client
			listener.gateway.client.channels.cache.set(ch.id, ch)

			if dispatch.event == 'CHANNEL_CREATE' {
				listener.dispatch_event(listener.events.on_channel_create, ch)
			} else {
				listener.dispatch_event(listener.events.on_channel_update, ch)
			}
		}
		'CHANNEL_DELETE' {
			mut ch := dispatch.decode[Channel]()!
			ch.client = listener.gateway.client
			listener.gateway.client.channels.cache.delete(ch.id)

			listener.dispatch_event(listener.events.on_channel_delete, ch)
		}
		'CHANNEL_INFO' {
			if listener.events.on_channel_info.len > 0 {
				ev := dispatch.decode[ChannelInfoEvent]()!
				listener.dispatch_event(listener.events.on_channel_info, ev)
			}
		}
		'CHANNEL_PINS_UPDATE' {
			if listener.events.on_channel_pins_update.len > 0 {
				ev := dispatch.decode[ChannelPinsUpdateEvent]()!
				listener.dispatch_event(listener.events.on_channel_pins_update, ev)
			}
		}
		'THREAD_CREATE' {
			mut ev := dispatch.decode[Channel]()!
			ev.client = listener.gateway.client
			listener.gateway.client.channels.cache.set(ev.id, ev)

			listener.dispatch_event(listener.events.on_thread_create, ev)
		}
		'THREAD_UPDATE' {
			mut ev := dispatch.decode[Channel]()!
			ev.client = listener.gateway.client
			listener.gateway.client.channels.cache.set(ev.id, ev)

			listener.dispatch_event(listener.events.on_thread_update, ev)
		}
		'THREAD_DELETE' {
			ev := dispatch.decode[ThreadDeleteEvent]()!
			listener.gateway.client.channels.cache.delete(ev.id)

			listener.dispatch_event(listener.events.on_thread_delete, ev)
		}
		'THREAD_LIST_SYNC' {
			mut ev := dispatch.decode[ThreadListSyncEvent]()!
			// Attach matching ThreadMember entries from ev.members onto each Channel before caching
			mut member_by_thread := map[string]ThreadMember{}
			for m in ev.members {
				if thread_id := m.id {
					member_by_thread[thread_id] = m
				}
			}
			for mut th in ev.threads {
				th.guild_id = ev.guild_id
				th.client = listener.gateway.client
				if m := member_by_thread[th.id] {
					th = Channel{
						...th
						member: m
					}
				}
				listener.gateway.client.channels.cache.set(th.id, th)
			}

			listener.dispatch_event(listener.events.on_thread_list_sync, ev)
		}
		'THREAD_MEMBER_UPDATE' {
			if listener.events.on_thread_member_update.len > 0 {
				ev := dispatch.decode[ThreadMemberUpdateEvent]()!
				listener.dispatch_event(listener.events.on_thread_member_update, ev)
			}
		}
		'THREAD_MEMBERS_UPDATE' {
			if listener.events.on_thread_members_update.len > 0 {
				ev := dispatch.decode[ThreadMembersUpdateEvent]()!
				listener.dispatch_event(listener.events.on_thread_members_update, ev)
			}
		}
		'ENTITLEMENT_CREATE' {
			if listener.events.on_entitlement_create.len > 0 {
				ev := dispatch.decode[Entitlement]()!
				listener.dispatch_event(listener.events.on_entitlement_create, ev)
			}
		}
		'ENTITLEMENT_UPDATE' {
			if listener.events.on_entitlement_update.len > 0 {
				ev := dispatch.decode[Entitlement]()!
				listener.dispatch_event(listener.events.on_entitlement_update, ev)
			}
		}
		'ENTITLEMENT_DELETE' {
			if listener.events.on_entitlement_delete.len > 0 {
				ev := dispatch.decode[Entitlement]()!
				listener.dispatch_event(listener.events.on_entitlement_delete, ev)
			}
		}
		'GUILD_CREATE' {
			mut guild := dispatch.decode[Guild]()!
			guild.bind(listener.gateway.client)

			if members := guild.members {
				for member in members {
					listener.gateway.client.guilds.upsert_member(guild.id, member)
				}
			}

			guild.members = none

			if mut channels := guild.channels {
				for mut ch in channels {
					ch.guild_id = guild.id
					ch.client = listener.gateway.client
					listener.gateway.client.channels.cache.set(ch.id, ch)
				}
			}
			if mut threads := guild.threads {
				for mut th in threads {
					th.guild_id = guild.id
					th.client = listener.gateway.client
					listener.gateway.client.channels.cache.set(th.id, th)
				}
			}

			listener.gateway.client.guilds.cache.set(guild.id, guild)

			is_new_join := listener.consume_new_guild(guild.id)
			listener.dispatch_event(listener.events.on_guild_create, guild)
			if is_new_join {
				listener.dispatch_event(listener.events.on_guild_join, guild)
			}
		}
		'GUILD_UPDATE' {
			mut guild := dispatch.decode[Guild]()!
			if existing := listener.gateway.client.guilds.cache.get(guild.id) {
				guild.merge_cached_state(existing)
			}
			guild.bind(listener.gateway.client)
			listener.gateway.client.guilds.cache.set(guild.id, guild)

			listener.dispatch_event(listener.events.on_guild_update, guild)
		}
		'GUILD_DELETE' {
			mut deleted := dispatch.decode[GuildDeleteEvent]()!
			if existing := listener.gateway.client.guilds.cache.get(deleted.id) {
				deleted.guild = existing
			}

			if deleted.unavailable or { false } {
				listener.mark_guild_unavailable(deleted.id)
				if mut existing := deleted.guild {
					existing.unavailable = true
					listener.gateway.client.guilds.cache.set(deleted.id, existing)
				}
			} else {
				listener.clear_tracked_guild(deleted.id)
				listener.gateway.client.guilds.cache.delete(deleted.id)
				listener.gateway.client.channels.delete_by_guild(deleted.id)
				listener.gateway.client.guilds.delete_members_by_guild(deleted.id)
			}

			listener.dispatch_event(listener.events.on_guild_delete, deleted)
		}
		'GUILD_AUDIT_LOG_ENTRY_CREATE' {
			if listener.events.on_guild_audit_log_entry_create.len > 0 {
				ev := dispatch.decode[GuildAuditLogEntryCreateEvent]()!
				listener.dispatch_event(listener.events.on_guild_audit_log_entry_create, ev)
			}
		}
		'GUILD_BAN_ADD' {
			if listener.events.on_guild_ban_add.len > 0 {
				ev := dispatch.decode[GuildBanEvent]()!
				listener.dispatch_event(listener.events.on_guild_ban_add, ev)
			}
		}
		'GUILD_BAN_REMOVE' {
			if listener.events.on_guild_ban_remove.len > 0 {
				ev := dispatch.decode[GuildBanEvent]()!
				listener.dispatch_event(listener.events.on_guild_ban_remove, ev)
			}
		}
		'GUILD_EMOJIS_UPDATE' {
			ev := dispatch.decode[GuildEmojisUpdateEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(ev.guild_id) {
				guild.emojis = ev.emojis
				listener.gateway.client.guilds.cache.set(ev.guild_id, guild)
			}

			listener.dispatch_event(listener.events.on_guild_emojis_update, ev)
		}
		'GUILD_STICKERS_UPDATE' {
			ev := dispatch.decode[GuildStickersUpdateEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(ev.guild_id) {
				guild.stickers = ev.stickers
				listener.gateway.client.guilds.cache.set(ev.guild_id, guild)
			}

			listener.dispatch_event(listener.events.on_guild_stickers_update, ev)
		}
		'GUILD_INTEGRATIONS_UPDATE' {
			if listener.events.on_guild_integrations_update.len > 0 {
				ev := dispatch.decode[GuildIntegrationsUpdateEvent]()!
				listener.dispatch_event(listener.events.on_guild_integrations_update, ev)
			}
		}
		'GUILD_MEMBER_ADD' {
			gm := dispatch.decode[GuildMember]()!
			if guild_id := gm.guild_id {
				listener.gateway.client.guilds.upsert_member(guild_id, gm)
			}

			listener.dispatch_event(listener.events.on_guild_member_add, gm)
		}
		'GUILD_MEMBER_UPDATE' {
			mut gm := dispatch.decode[GuildMemberUpdateEvent]()!
			gm.bind(listener.gateway.client)
			listener.gateway.client.users.upsert(gm.user)
			mut member := listener.gateway.client.guilds.member_cache.get('${gm.guild_id}:${gm.user.id}') or {
				GuildMember{}
			}
			member.user = gm.user
			member.nick = gm.nick
			member.avatar = gm.avatar
			member.roles = gm.roles
			if joined_at := gm.joined_at {
				member.joined_at = joined_at
			}
			member.premium_since = gm.premium_since
			if deaf := gm.deaf {
				member.deaf = deaf
			}
			if mute := gm.mute {
				member.mute = mute
			}
			member.pending = gm.pending
			member.communication_disabled_until = gm.communication_disabled_until
			listener.gateway.client.guilds.upsert_member(gm.guild_id, member)

			listener.dispatch_event(listener.events.on_guild_member_update, gm)
		}
		'GUILD_MEMBER_REMOVE' {
			ev := dispatch.decode[GuildMemberRemoveEvent]()!
			listener.gateway.client.users.upsert(ev.user)
			listener.gateway.client.guilds.delete_member(ev.guild_id, ev.user.id)

			listener.dispatch_event(listener.events.on_guild_member_remove, ev)
		}
		'GUILD_MEMBERS_CHUNK' {
			ev := dispatch.decode[GuildMembersChunkEvent]()!
			for member in ev.members {
				listener.gateway.client.guilds.upsert_member(ev.guild_id, member)
			}

			listener.dispatch_event(listener.events.on_guild_members_chunk, ev)
		}
		'GUILD_ROLE_CREATE', 'GUILD_ROLE_UPDATE' {
			role_event := dispatch.decode[GuildRoleEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(role_event.guild_id) {
				guild.upsert_role(role_event.role)
				listener.gateway.client.guilds.cache.set(role_event.guild_id, guild)
			}

			if dispatch.event == 'GUILD_ROLE_CREATE' {
				listener.dispatch_event(listener.events.on_guild_role_create, role_event)
			} else {
				listener.dispatch_event(listener.events.on_guild_role_update, role_event)
			}
		}
		'GUILD_ROLE_DELETE' {
			role_event := dispatch.decode[GuildRoleDeleteEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(role_event.guild_id) {
				guild.remove_role(role_event.role_id)
				listener.gateway.client.guilds.cache.set(role_event.guild_id, guild)
			}

			listener.dispatch_event(listener.events.on_guild_role_delete, role_event)
		}
		'GUILD_SCHEDULED_EVENT_CREATE' {
			if listener.events.on_guild_scheduled_event_create.len > 0 {
				ev := dispatch.decode[GuildScheduledEvent]()!
				listener.dispatch_event(listener.events.on_guild_scheduled_event_create, ev)
			}
		}
		'GUILD_SCHEDULED_EVENT_UPDATE' {
			if listener.events.on_guild_scheduled_event_update.len > 0 {
				ev := dispatch.decode[GuildScheduledEvent]()!
				listener.dispatch_event(listener.events.on_guild_scheduled_event_update, ev)
			}
		}
		'GUILD_SCHEDULED_EVENT_DELETE' {
			if listener.events.on_guild_scheduled_event_delete.len > 0 {
				ev := dispatch.decode[GuildScheduledEvent]()!
				listener.dispatch_event(listener.events.on_guild_scheduled_event_delete, ev)
			}
		}
		'GUILD_SCHEDULED_EVENT_USER_ADD' {
			if listener.events.on_guild_scheduled_event_user_add.len > 0 {
				ev := dispatch.decode[GuildScheduledEventUserAddEvent]()!
				listener.dispatch_event(listener.events.on_guild_scheduled_event_user_add, ev)
			}
		}
		'GUILD_SCHEDULED_EVENT_USER_REMOVE' {
			if listener.events.on_guild_scheduled_event_user_remove.len > 0 {
				ev := dispatch.decode[GuildScheduledEventUserRemoveEvent]()!
				listener.dispatch_event(listener.events.on_guild_scheduled_event_user_remove, ev)
			}
		}
		'GUILD_SOUNDBOARD_SOUND_CREATE' {
			if listener.events.on_guild_soundboard_sound_create.len > 0 {
				ev := dispatch.decode[SoundboardSound]()!
				listener.dispatch_event(listener.events.on_guild_soundboard_sound_create, ev)
			}
		}
		'GUILD_SOUNDBOARD_SOUND_UPDATE' {
			if listener.events.on_guild_soundboard_sound_update.len > 0 {
				ev := dispatch.decode[SoundboardSound]()!
				listener.dispatch_event(listener.events.on_guild_soundboard_sound_update, ev)
			}
		}
		'GUILD_SOUNDBOARD_SOUND_DELETE' {
			if listener.events.on_guild_soundboard_sound_delete.len > 0 {
				ev := dispatch.decode[GuildSoundboardSoundDeleteEvent]()!
				listener.dispatch_event(listener.events.on_guild_soundboard_sound_delete, ev)
			}
		}
		'GUILD_SOUNDBOARD_SOUNDS_UPDATE', 'SOUNDBOARD_SOUNDS_UPDATE' {
			if listener.events.on_guild_soundboard_sounds_update.len > 0 {
				ev := dispatch.decode[SoundboardSoundsUpdateEvent]()!
				listener.dispatch_event(listener.events.on_guild_soundboard_sounds_update, ev)
			}
		}
		'INTEGRATION_CREATE' {
			if listener.events.on_integration_create.len > 0 {
				ev := dispatch.decode[IntegrationCreateUpdateEvent]()!
				listener.dispatch_event(listener.events.on_integration_create, ev)
			}
		}
		'INTEGRATION_UPDATE' {
			if listener.events.on_integration_update.len > 0 {
				ev := dispatch.decode[IntegrationCreateUpdateEvent]()!
				listener.dispatch_event(listener.events.on_integration_update, ev)
			}
		}
		'INTEGRATION_DELETE' {
			if listener.events.on_integration_delete.len > 0 {
				ev := dispatch.decode[IntegrationEvent]()!
				listener.dispatch_event(listener.events.on_integration_delete, ev)
			}
		}
		'INTERACTION_CREATE' {
			mut interaction := dispatch.decode[InteractionCreateEvent]()!
			interaction.client = listener.gateway.client
			if mut msg := interaction.message {
				msg.client = listener.gateway.client
				interaction.message = msg
			}
			if guild_id := interaction.guild_id {
				if member := interaction.member {
					listener.gateway.client.guilds.upsert_member(guild_id, member)
				}
			} else if user := interaction.user {
				listener.gateway.client.users.upsert(user)
			}

			listener.dispatch_event(listener.events.on_interaction_create, interaction)
		}
		'INVITE_CREATE' {
			if listener.events.on_invite_create.len > 0 {
				ev := dispatch.decode[InviteCreateEvent]()!
				listener.dispatch_event(listener.events.on_invite_create, ev)
			}
		}
		'INVITE_DELETE' {
			if listener.events.on_invite_delete.len > 0 {
				ev := dispatch.decode[InviteDeleteEvent]()!
				listener.dispatch_event(listener.events.on_invite_delete, ev)
			}
		}
		'MESSAGE_CREATE' {
			mut msg := dispatch.decode[Message]()!
			msg.client = listener.gateway.client
			listener.gateway.client.users.upsert(msg.author)

			listener.dispatch_event(listener.events.on_message_create, msg)
		}
		'MESSAGE_UPDATE' {
			if listener.events.on_message_update.len > 0 {
				mut msg := dispatch.decode[Message]()!
				msg.client = listener.gateway.client
				listener.dispatch_event(listener.events.on_message_update, msg)
			}
		}
		'MESSAGE_DELETE' {
			if listener.events.on_message_delete.len > 0 {
				ev := dispatch.decode[MessageDeleteEvent]()!
				listener.dispatch_event(listener.events.on_message_delete, ev)
			}
		}
		'MESSAGE_DELETE_BULK' {
			if listener.events.on_message_delete_bulk.len > 0 {
				ev := dispatch.decode[MessageDeleteBulkEvent]()!
				listener.dispatch_event(listener.events.on_message_delete_bulk, ev)
			}
		}
		'MESSAGE_REACTION_ADD' {
			if listener.events.on_message_reaction_add.len > 0 {
				ev := dispatch.decode[MessageReactionEvent]()!
				listener.dispatch_event(listener.events.on_message_reaction_add, ev)
			}
		}
		'MESSAGE_REACTION_REMOVE' {
			if listener.events.on_message_reaction_remove.len > 0 {
				ev := dispatch.decode[MessageReactionRemoveEvent]()!
				listener.dispatch_event(listener.events.on_message_reaction_remove, ev)
			}
		}
		'MESSAGE_REACTION_REMOVE_ALL' {
			if listener.events.on_message_reaction_remove_all.len > 0 {
				ev := dispatch.decode[MessageReactionRemoveAllEvent]()!
				listener.dispatch_event(listener.events.on_message_reaction_remove_all, ev)
			}
		}
		'MESSAGE_REACTION_REMOVE_EMOJI' {
			if listener.events.on_message_reaction_remove_emoji.len > 0 {
				ev := dispatch.decode[MessageReactionRemoveEmojiEvent]()!
				listener.dispatch_event(listener.events.on_message_reaction_remove_emoji, ev)
			}
		}
		'MESSAGE_POLL_VOTE_ADD' {
			if listener.events.on_message_poll_vote_add.len > 0 {
				ev := dispatch.decode[MessagePollVoteEvent]()!
				listener.dispatch_event(listener.events.on_message_poll_vote_add, ev)
			}
		}
		'MESSAGE_POLL_VOTE_REMOVE' {
			if listener.events.on_message_poll_vote_remove.len > 0 {
				ev := dispatch.decode[MessagePollVoteRemoveEvent]()!
				listener.dispatch_event(listener.events.on_message_poll_vote_remove, ev)
			}
		}
		'PRESENCE_UPDATE' {
			if listener.events.on_presence_update.len > 0 {
				ev := dispatch.decode[PresenceUpdateEvent]()!
				listener.dispatch_event(listener.events.on_presence_update, ev)
			}
		}
		'STAGE_INSTANCE_CREATE' {
			if listener.events.on_stage_instance_create.len > 0 {
				ev := dispatch.decode[StageInstance]()!
				listener.dispatch_event(listener.events.on_stage_instance_create, ev)
			}
		}
		'STAGE_INSTANCE_UPDATE' {
			if listener.events.on_stage_instance_update.len > 0 {
				ev := dispatch.decode[StageInstance]()!
				listener.dispatch_event(listener.events.on_stage_instance_update, ev)
			}
		}
		'STAGE_INSTANCE_DELETE' {
			if listener.events.on_stage_instance_delete.len > 0 {
				ev := dispatch.decode[StageInstance]()!
				listener.dispatch_event(listener.events.on_stage_instance_delete, ev)
			}
		}
		'SUBSCRIPTION_CREATE' {
			if listener.events.on_subscription_create.len > 0 {
				ev := dispatch.decode[SubscriptionEvent]()!
				listener.dispatch_event(listener.events.on_subscription_create, ev)
			}
		}
		'SUBSCRIPTION_UPDATE' {
			if listener.events.on_subscription_update.len > 0 {
				ev := dispatch.decode[SubscriptionEvent]()!
				listener.dispatch_event(listener.events.on_subscription_update, ev)
			}
		}
		'SUBSCRIPTION_DELETE' {
			if listener.events.on_subscription_delete.len > 0 {
				ev := dispatch.decode[SubscriptionEvent]()!
				listener.dispatch_event(listener.events.on_subscription_delete, ev)
			}
		}
		'TYPING_START' {
			if listener.events.on_typing_start.len > 0 {
				ev := dispatch.decode[TypingStartEvent]()!
				listener.dispatch_event(listener.events.on_typing_start, ev)
			}
		}
		'USER_UPDATE' {
			user := dispatch.decode[User]()!
			listener.gateway.client.users.upsert(user)

			listener.dispatch_event(listener.events.on_user_update, user)
		}
		'VOICE_CHANNEL_EFFECT_SEND' {
			if listener.events.on_voice_channel_effect_send.len > 0 {
				ev := dispatch.decode[VoiceChannelEffectSendEvent]()!
				listener.dispatch_event(listener.events.on_voice_channel_effect_send, ev)
			}
		}
		'VOICE_STATE_UPDATE' {
			vs := dispatch.decode[VoiceStateEvent]()!
			if guild_id := vs.guild_id {
				if mut guild := listener.gateway.client.guilds.cache.get(guild_id) {
					guild.update_voice_state(vs)
					listener.gateway.client.guilds.cache.set(guild_id, guild)
				}
				if member := vs.member {
					listener.gateway.client.guilds.upsert_member(guild_id, member)
				}
			}

			listener.dispatch_event(listener.events.on_voice_state_update, vs)
		}
		'VOICE_SERVER_UPDATE' {
			if listener.events.on_voice_server_update.len > 0 {
				ev := dispatch.decode[VoiceServerEvent]()!
				listener.dispatch_event(listener.events.on_voice_server_update, ev)
			}
		}
		'WEBHOOKS_UPDATE' {
			if listener.events.on_webhooks_update.len > 0 {
				ev := dispatch.decode[WebhooksUpdateEvent]()!
				listener.dispatch_event(listener.events.on_webhooks_update, ev)
			}
		}
		else {}
	}

	if listener.events.on_raw_dispatch.len > 0 {
		raw_handlers := listener.events.on_raw_dispatch.clone()
		listener.enqueue_task(fn [mut listener, raw_handlers, dispatch] () {
			for handler in raw_handlers {
				handler(dispatch) or {
					listener.emit_debug('!! on_raw_dispatch failed (${dispatch.event}): ${err}')
					listener.emit_error(GatewayError{
						message: err.msg()
					})
				}
			}
		})
	}

	if handler := listener.on_dispatch {
		listener.enqueue_task(fn [mut listener, handler, dispatch] () {
			handler(dispatch) or {
				listener.emit_debug('!! on_dispatch failed (${dispatch.event}): ${err}')
				listener.emit_error(GatewayError{
					message: err.msg()
				})
			}
		})
	}
}

fn gateway_listener_on_message(mut ws websocket.Client, msg &websocket.Message, ref voidptr) ! {
	mut listener := unsafe { &GatewayClientListener(ref) }
	if msg.opcode != .text_frame {
		return
	}
	raw := msg.payload.bytestr()
	payload := json2.decode[GatewayPayload](raw) or {
		msg_err := 'Invalid Gateway payload: ${err}'
		listener.emit_debug('<- Failed to decode Gateway payload (${raw.len} bytes): ${err}')
		listener.emit_error(GatewayError{
			message: msg_err
		})
		return error(msg_err)
	}
	if sequence := payload.s {
		listener.gateway.set_sequence(sequence)
	}
	match payload.op {
		10 {
			interval := gateway_heartbeat_interval(raw) or {
				listener.emit_debug('<- Invalid OP 10 HELLO payload: ${err}')
				listener.emit_error(GatewayError{
					message: err.msg()
				})
				return err
			}
			listener.gateway.set_heartbeat_interval(interval)
			listener.gateway.heartbeat_tracker.start(interval)!
			is_resuming := listener.gateway.session_id != ''
			listener.gateway.set_state(if is_resuming {
				.resuming
			} else {
				.identifying
			})
			listener.emit_debug('<- Received OP 10 HELLO (heartbeat_interval: ${interval}ms)')
			seq := listener.gateway.get_sequence()
			send_desc := if is_resuming {
				'OP 6 RESUME (session_id: ${listener.gateway.session_id}, seq: ${seq})'
			} else {
				'OP 2 IDENTIFY (intents: ${listener.gateway.intents})'
			}
			listener.emit_debug('-> Sending ${send_desc}')
			identify_or_resume := if is_resuming {
				gateway_resume_payload(listener.gateway.client.token, listener.gateway.session_id,
					seq)
			} else {
				gateway_identify_payload(listener.gateway.client.token, listener.gateway.intents,
					listener.gateway.identify_properties)
			}
			listener.gateway.write_ws(mut ws, identify_or_resume)!
		}
		1 {
			listener.emit_debug('<- Received server-requested heartbeat (OP 1)')
			if listener.gateway.heartbeat_tracker.is_awaiting_ack() {
				listener.gateway.set_state(.reconnecting)
				listener.emit_error(GatewayError{
					message: 'Gateway missed a heartbeat ACK'
				})
				return error('Gateway missed a heartbeat ACK')
			}
			seq := listener.gateway.get_sequence()
			listener.emit_debug('-> Sending OP 1 Heartbeat (seq: ${seq})')
			listener.gateway.write_ws(mut ws, gateway_heartbeat_payload(seq))!
			listener.gateway.heartbeat_tracker.mark_sent(time.now().unix_milli())
		}
		11 {
			listener.gateway.heartbeat_tracker.acknowledge(time.now().unix_milli())
			latency := listener.gateway.ping()
			listener.emit_debug('<- Received Heartbeat ACK (OP 11) — latency: ${latency}ms')
			listener.dispatch_event(listener.events.on_heartbeat_ack, latency)
		}
		3 {
			presence := json2.decode[PresenceUpdateParams](payload.d.json_str()) or {
				msg_err := 'Invalid Gateway presence update: ${err}'
				listener.emit_debug('<- Failed to decode OP 3 Presence Update: ${err}')
				listener.emit_error(GatewayError{
					message: msg_err
				})
				return error(msg_err)
			}
			listener.gateway.last_presence = presence
			listener.emit_debug('<- Received OP 3 Presence updated (status: ${presence.status.str()}, activities: ${presence.activities.len})')
		}
		7 {
			listener.gateway.set_state(.reconnecting)
			listener.emit_debug('<- Received OP 7 Reconnect from Discord')
			listener.emit_reconnect(listener.gateway.session_id != '')
			listener.emit_error(GatewayError{
				message: 'Gateway requested reconnect'
			})
			return error('Gateway requested reconnect')
		}
		9 {
			listener.gateway.set_state(.reconnecting)
			resumable := payload.d.bool()
			if !resumable {
				listener.gateway.session_id = ''
			}
			listener.emit_debug('<- Received OP 9 Invalid Session (resumable: ${resumable})')
			listener.emit_reconnect(resumable)
			msg_err := if resumable {
				'Gateway invalidated session; reconnect may resume'
			} else {
				'Gateway invalidated session; identify required'
			}
			listener.emit_error(GatewayError{
				message: msg_err
			})
			return error(msg_err)
		}
		0 {
			dispatch := GatewayDispatch{
				op:       payload.op
				event:    payload.t or { '' }
				sequence: payload.s
				data:     payload.d
			}
			seq_label := if seq := payload.s { '${seq}' } else { 'none' }
			listener.emit_debug('<- Received OP 0 DISPATCH (${dispatch.event}, seq: ${seq_label}, ${raw.len} bytes)')
			listener.emit_dispatch(dispatch) or {
				listener.emit_debug('!! Failed to handle DISPATCH (${dispatch.event}): ${err}')
				listener.emit_error(GatewayError{
					message: err.msg()
				})
				return err
			}
		}
		else {
			listener.emit_debug('<- Received unhandled Gateway opcode (OP ${payload.op})')
		}
	}
}

pub fn gateway_presence_payload(presence PresenceUpdateParams) string {
	since_json := if since := presence.since { '${since}' } else { 'null' }
	mut activities_json := []string{}
	for act in presence.activities {
		url_part := if url := act.url { ',"url":${json2.encode(url)}' } else { '' }
		activities_json << '{"name":${json2.encode(act.name)},"type":${act.activity_type}${url_part}}'
	}
	return '{"op":3,"d":{"since":${since_json},"activities":[${activities_json.join(',')}],"status":"${presence.status.str()}","afk":${presence.afk}}}'
}

pub fn (mut listener GatewayClientListener) set_presence(presence PresenceUpdateParams) ! {
	if listener.gateway.get_state() != .ready {
		return error('GATEWAY_NOT_READY')
	}
	if isnil(listener.gateway.client.ws) || listener.gateway.client.ws.get_state() != .open {
		return error('GATEWAY_WEBSOCKET_NOT_CONNECTED')
	}
	listener.emit_debug('-> Sending OP 3 Presence Update (status: ${presence.status.str()}, activities: ${presence.activities.len}, afk: ${presence.afk})')
	listener.gateway.write_ws(mut listener.gateway.client.ws, gateway_presence_payload(presence))!
	listener.gateway.last_presence = presence
}

pub fn (mut this Client) set_presence(presence PresenceUpdateParams) ! {
	if isnil(this.gateway) {
		return error('GATEWAY_NOT_CONNECTED')
	}
	this.gateway.listener.set_presence(presence)!
}

pub fn (mut listener GatewayClientListener) heartbeat(mut ws websocket.Client, now_ms i64) ! {
	seq := listener.gateway.get_sequence()
	sent := listener.gateway.heartbeat_tracker.heartbeat(mut listener.gateway, mut ws, seq,
		now_ms) or {
		listener.emit_debug('!! Heartbeat failed: ${err}')
		return err
	}
	if sent {
		listener.emit_debug('-> Sending OP 1 Heartbeat (seq: ${seq})')
	}
}

pub fn (mut listener GatewayClientListener) connect(gateway_url string) !&websocket.Client {
	if listener.gateway.client.token.len == 0 {
		return error('BOT_TOKEN_NOT_FOUND')
	}
	listener.start_workers(default_gateway_workers)
	url := gateway_url.trim_right('/')
	listener.emit_debug('Connecting to Gateway: ${url}/?v=10&encoding=json')
	if listener.gateway.get_state() == .reconnecting {
		listener.emit_reconnect(listener.gateway.session_id != '')
	}
	mut ws := websocket.new_client('${url}/?v=10&encoding=json', websocket.ClientOpt{
		read_timeout: time.infinite
	})!
	ws.logger.set_level(.disabled)
	ws.on_message_ref(gateway_listener_on_message, voidptr(listener))
	ws.on_close_ref(gateway_listener_on_close, voidptr(listener))
	ws.on_error_ref(fn (mut ws websocket.Client, err string, ref voidptr) ! {
		mut listener := unsafe { &GatewayClientListener(ref) }
		listener.emit_debug('!! WebSocket error: ${err}')
		listener.emit_error(GatewayError{
			message: err
		})
	}, voidptr(listener))
	ws.connect()!
	listener.gateway.set_state(.awaiting_hello)
	listener.emit_debug('WebSocket connected; awaiting OP 10 HELLO')
	return ws
}

fn (mut listener GatewayClientListener) emit_debug(msg string) {
	formatted := if msg.starts_with('[Gateway]: ') { msg } else { '[Gateway]: ${msg}' }
	if listener.events.on_debug.len > 0 {
		listener.dispatch_event(listener.events.on_debug, GatewayDebugEvent{
			message: formatted
		})
		return
	}
	if !isnil(listener.gateway) && !isnil(listener.gateway.client) {
		listener.gateway.client.emit_debug(formatted)
	}
}

fn (mut listener GatewayClientListener) emit_disconnect(code int, reason string, resumable bool) {
	listener.dispatch_event(listener.events.on_disconnect, GatewayDisconnectEvent{
		code:      code
		reason:    reason
		resumable: resumable
	})
}

fn (mut listener GatewayClientListener) emit_reconnect(resuming bool) {
	listener.dispatch_event(listener.events.on_reconnect, GatewayReconnectEvent{
		attempt:    listener.gateway.reconnect_attempt
		resuming:   resuming
		session_id: listener.gateway.session_id
	})
}

pub fn (dispatch GatewayDispatch) decode[T]() !T {
	return json2.decode[T](dispatch.data.json_str()) or {
		return error('Failed to decode ${dispatch.event} dispatch: ${err}')
	}
}

pub struct HeartbeatTracker {
pub mut:
	interval_ms       int
	last_heartbeat_at i64
	awaiting_ack      bool
	latency_ms        i64 = -1 // -1 until first OP 11 ACK is received
	mutex             sync.Mutex
}

pub fn (mut tracker HeartbeatTracker) start(interval_ms int) ! {
	if interval_ms <= 0 {
		return error('Gateway heartbeat interval must be positive')
	}
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	tracker.interval_ms = interval_ms
	tracker.last_heartbeat_at = 0
	tracker.awaiting_ack = false
	tracker.latency_ms = -1
}

pub fn (mut tracker HeartbeatTracker) is_awaiting_ack() bool {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	return tracker.awaiting_ack
}

pub fn (mut tracker HeartbeatTracker) get_latency() i64 {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	return tracker.latency_ms
}

pub fn (mut tracker HeartbeatTracker) heartbeat_due(now_ms i64) bool {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	return tracker.interval_ms > 0 && (tracker.last_heartbeat_at == 0
		|| now_ms - tracker.last_heartbeat_at >= tracker.interval_ms)
}

pub fn (mut tracker HeartbeatTracker) mark_sent(now_ms i64) {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	tracker.last_heartbeat_at = now_ms
	tracker.awaiting_ack = true
}

pub fn (mut tracker HeartbeatTracker) acknowledge(now_ms i64) {
	tracker.mutex.@lock()
	defer {
		tracker.mutex.unlock()
	}
	if tracker.last_heartbeat_at > 0 {
		tracker.latency_ms = now_ms - tracker.last_heartbeat_at
	}
	tracker.awaiting_ack = false
}

pub fn (mut tracker HeartbeatTracker) heartbeat(mut gw GatewayClient, mut ws websocket.Client, sequence ?int, now_ms i64) !bool {
	tracker.mutex.@lock()
	due := tracker.interval_ms > 0 && (tracker.last_heartbeat_at == 0
		|| now_ms - tracker.last_heartbeat_at >= tracker.interval_ms)
	if !due {
		tracker.mutex.unlock()
		return false
	}
	if tracker.awaiting_ack {
		tracker.mutex.unlock()
		return error('Gateway heartbeat ACK was not received before the next heartbeat')
	}
	tracker.mutex.unlock()

	gw.write_ws(mut ws, gateway_heartbeat_payload(sequence))!
	tracker.mark_sent(now_ms)
	return true
}

fn gateway_listener_on_close(mut ws websocket.Client, code int, reason string, ref voidptr) ! {
	mut listener := unsafe { &GatewayClientListener(ref) }
	_ = ws.get_state()
	// Ignore follow-up 1000 client close frame if a real close/error was already processed
	if code == 1000 && listener.last_error != none {
		return
	}
	fatal := code in [4004, 4010, 4011, 4012, 4013, 4014]
	resumable := !fatal && code !in [4007, 4009]
	listener.gateway.set_state(if fatal { .closed } else { .reconnecting })
	if !resumable {
		listener.gateway.session_id = ''
	}
	clean_reason := if reason != '' { reason } else { 'Connection closed' }
	listener.emit_debug('WebSocket closed (${code}): ${clean_reason} (resumable: ${resumable})')
	listener.emit_disconnect(code, clean_reason, resumable)
	listener.emit_error(GatewayError{
		code:    code
		message: clean_reason
		fatal:   fatal
	})
}

pub fn (mut listener GatewayClientListener) listen(mut ws websocket.Client) ! {
	listener.emit_debug('Listening for Gateway events')
	ws.listen()!
}

pub struct GatewayInvalidSession {
pub:
	resumable bool
}

pub struct GatewayHeartbeatAck {
pub:
	op int
}

pub struct GatewayReconnect {
pub:
	op int
}

pub struct GatewaySessionStartLimit {
pub:
	total           int
	remaining       int
	reset_after     int
	max_concurrency int
}

pub struct GatewayBotInfo {
pub:
	url                 string
	shards              int
	session_start_limit GatewaySessionStartLimit
}
