module core

import sync
import json2

// GatewayClientListener owns the gateway event worker pool, guild tracking state, and dispatch routing.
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
	events_mutex           sync.RwMutex
	guild_state_mutex      sync.Mutex
	pending_startup_guilds map[string]bool
	unavailable_guilds     map[string]bool
}

// new_gateway_listener creates a GatewayClientListener and starts its default dispatch worker pool.
pub fn new_gateway_listener(gateway &GatewayClient, on_dispatch ?GatewayDispatchHandler) &GatewayClientListener {
	mut listener := &GatewayClientListener{
		gateway:        gateway
		on_dispatch:    on_dispatch
		dispatch_queue: chan GatewayTask{cap: default_gateway_queue_size}
	}
	listener.start_workers(default_gateway_workers)
	return listener
}

// start_workers launches worker_count background dispatch workers if the pool is not already running.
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

// enqueue_task schedules task on the dispatch worker pool, spawning a fallback goroutine if saturated.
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

fn (mut listener GatewayClientListener) forward[T](dispatch GatewayDispatch, handlers []fn (T)) ! {
	if handlers.len > 0 {
		ev := dispatch.decode[T]()!
		listener.dispatch_event(handlers, ev)
	}
}

fn (mut listener GatewayClientListener) emit_dispatch(dispatch GatewayDispatch) ! {
	listener.route_dispatch_event(dispatch)!
	listener.dispatch_raw_handlers(dispatch)
}

fn (mut listener GatewayClientListener) dispatch_raw_handlers(dispatch GatewayDispatch) {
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

fn (mut listener GatewayClientListener) route_dispatch_event(dispatch GatewayDispatch) ! {
	match dispatch.event {
		'READY' { listener.handle_ready_event(dispatch)! }
		'RESUMED' { listener.handle_resumed_event(dispatch) }
		'RATE_LIMITED' {
			listener.forward[RateLimitedEvent](dispatch, listener.events.on_rate_limited)!
		}
		'APPLICATION_COMMAND_PERMISSIONS_UPDATE' {
			listener.forward[ApplicationCommandPermissionsUpdateEvent](dispatch, listener.events.on_application_command_permissions_update)!
		}
		'AUTO_MODERATION_RULE_CREATE' {
			listener.forward[AutoModerationRule](dispatch, listener.events.on_auto_moderation_rule_create)!
		}
		'AUTO_MODERATION_RULE_UPDATE' {
			listener.forward[AutoModerationRule](dispatch, listener.events.on_auto_moderation_rule_update)!
		}
		'AUTO_MODERATION_RULE_DELETE' {
			listener.forward[AutoModerationRule](dispatch, listener.events.on_auto_moderation_rule_delete)!
		}
		'AUTO_MODERATION_ACTION_EXECUTION' {
			listener.forward[AutoModerationActionExecutionEvent](dispatch, listener.events.on_auto_moderation_action_execution)!
		}
		'CHANNEL_CREATE', 'CHANNEL_UPDATE' { listener.handle_channel_upsert(dispatch)! }
		'CHANNEL_DELETE' { listener.handle_channel_delete(dispatch)! }
		'CHANNEL_INFO' {
			listener.forward[ChannelInfoEvent](dispatch, listener.events.on_channel_info)!
		}
		'CHANNEL_PINS_UPDATE' {
			listener.forward[ChannelPinsUpdateEvent](dispatch, listener.events.on_channel_pins_update)!
		}
		'THREAD_CREATE' { listener.handle_thread_upsert(dispatch, true)! }
		'THREAD_UPDATE' { listener.handle_thread_upsert(dispatch, false)! }
		'THREAD_DELETE' { listener.handle_thread_delete(dispatch)! }
		'THREAD_LIST_SYNC' { listener.handle_thread_list_sync(dispatch)! }
		'THREAD_MEMBER_UPDATE' {
			listener.forward[ThreadMemberUpdateEvent](dispatch, listener.events.on_thread_member_update)!
		}
		'THREAD_MEMBERS_UPDATE' {
			listener.forward[ThreadMembersUpdateEvent](dispatch, listener.events.on_thread_members_update)!
		}
		'ENTITLEMENT_CREATE' {
			listener.forward[Entitlement](dispatch, listener.events.on_entitlement_create)!
		}
		'ENTITLEMENT_UPDATE' {
			listener.forward[Entitlement](dispatch, listener.events.on_entitlement_update)!
		}
		'ENTITLEMENT_DELETE' {
			listener.forward[Entitlement](dispatch, listener.events.on_entitlement_delete)!
		}
		'GUILD_CREATE' { listener.handle_guild_create(dispatch)! }
		'GUILD_UPDATE' { listener.handle_guild_update(dispatch)! }
		'GUILD_DELETE' { listener.handle_guild_delete(dispatch)! }
		'GUILD_AUDIT_LOG_ENTRY_CREATE' {
			listener.forward[GuildAuditLogEntryCreateEvent](dispatch, listener.events.on_guild_audit_log_entry_create)!
		}
		'GUILD_BAN_ADD' {
			listener.forward[GuildBanEvent](dispatch, listener.events.on_guild_ban_add)!
		}
		'GUILD_BAN_REMOVE' {
			listener.forward[GuildBanEvent](dispatch, listener.events.on_guild_ban_remove)!
		}
		'GUILD_EMOJIS_UPDATE' { listener.handle_guild_emojis_update(dispatch)! }
		'GUILD_STICKERS_UPDATE' { listener.handle_guild_stickers_update(dispatch)! }
		'GUILD_INTEGRATIONS_UPDATE' {
			listener.forward[GuildIntegrationsUpdateEvent](dispatch, listener.events.on_guild_integrations_update)!
		}
		'GUILD_MEMBER_ADD' { listener.handle_guild_member_add(dispatch)! }
		'GUILD_MEMBER_UPDATE' { listener.handle_guild_member_update(dispatch)! }
		'GUILD_MEMBER_REMOVE' { listener.handle_guild_member_remove(dispatch)! }
		'GUILD_MEMBERS_CHUNK' { listener.handle_guild_members_chunk(dispatch)! }
		'GUILD_ROLE_CREATE', 'GUILD_ROLE_UPDATE' { listener.handle_guild_role_upsert(dispatch)! }
		'GUILD_ROLE_DELETE' { listener.handle_guild_role_delete(dispatch)! }
		'GUILD_SCHEDULED_EVENT_CREATE' {
			listener.forward[GuildScheduledEvent](dispatch, listener.events.on_guild_scheduled_event_create)!
		}
		'GUILD_SCHEDULED_EVENT_UPDATE' {
			listener.forward[GuildScheduledEvent](dispatch, listener.events.on_guild_scheduled_event_update)!
		}
		'GUILD_SCHEDULED_EVENT_DELETE' {
			listener.forward[GuildScheduledEvent](dispatch, listener.events.on_guild_scheduled_event_delete)!
		}
		'GUILD_SCHEDULED_EVENT_USER_ADD' {
			listener.forward[GuildScheduledEventUserAddEvent](dispatch, listener.events.on_guild_scheduled_event_user_add)!
		}
		'GUILD_SCHEDULED_EVENT_USER_REMOVE' {
			listener.forward[GuildScheduledEventUserRemoveEvent](dispatch, listener.events.on_guild_scheduled_event_user_remove)!
		}
		'GUILD_SOUNDBOARD_SOUND_CREATE' {
			listener.forward[SoundboardSound](dispatch, listener.events.on_guild_soundboard_sound_create)!
		}
		'GUILD_SOUNDBOARD_SOUND_UPDATE' {
			listener.forward[SoundboardSound](dispatch, listener.events.on_guild_soundboard_sound_update)!
		}
		'GUILD_SOUNDBOARD_SOUND_DELETE' {
			listener.forward[GuildSoundboardSoundDeleteEvent](dispatch, listener.events.on_guild_soundboard_sound_delete)!
		}
		'GUILD_SOUNDBOARD_SOUNDS_UPDATE', 'SOUNDBOARD_SOUNDS_UPDATE' {
			listener.forward[SoundboardSoundsUpdateEvent](dispatch, listener.events.on_guild_soundboard_sounds_update)!
		}
		'INTEGRATION_CREATE' {
			listener.forward[IntegrationCreateUpdateEvent](dispatch, listener.events.on_integration_create)!
		}
		'INTEGRATION_UPDATE' {
			listener.forward[IntegrationCreateUpdateEvent](dispatch, listener.events.on_integration_update)!
		}
		'INTEGRATION_DELETE' {
			listener.forward[IntegrationEvent](dispatch, listener.events.on_integration_delete)!
		}
		'INTERACTION_CREATE' { listener.handle_interaction_create(dispatch)! }
		'INVITE_CREATE' {
			listener.forward[InviteCreateEvent](dispatch, listener.events.on_invite_create)!
		}
		'INVITE_DELETE' {
			listener.forward[InviteDeleteEvent](dispatch, listener.events.on_invite_delete)!
		}
		'MESSAGE_CREATE' { listener.handle_message_create(dispatch)! }
		'MESSAGE_UPDATE' { listener.handle_message_update(dispatch)! }
		'MESSAGE_DELETE' {
			listener.forward[MessageDeleteEvent](dispatch, listener.events.on_message_delete)!
		}
		'MESSAGE_DELETE_BULK' {
			listener.forward[MessageDeleteBulkEvent](dispatch, listener.events.on_message_delete_bulk)!
		}
		'MESSAGE_REACTION_ADD' {
			listener.forward[MessageReactionEvent](dispatch, listener.events.on_message_reaction_add)!
		}
		'MESSAGE_REACTION_REMOVE' {
			listener.forward[MessageReactionRemoveEvent](dispatch, listener.events.on_message_reaction_remove)!
		}
		'MESSAGE_REACTION_REMOVE_ALL' {
			listener.forward[MessageReactionRemoveAllEvent](dispatch, listener.events.on_message_reaction_remove_all)!
		}
		'MESSAGE_REACTION_REMOVE_EMOJI' {
			listener.forward[MessageReactionRemoveEmojiEvent](dispatch, listener.events.on_message_reaction_remove_emoji)!
		}
		'MESSAGE_POLL_VOTE_ADD' {
			listener.forward[MessagePollVoteEvent](dispatch, listener.events.on_message_poll_vote_add)!
		}
		'MESSAGE_POLL_VOTE_REMOVE' {
			listener.forward[MessagePollVoteRemoveEvent](dispatch, listener.events.on_message_poll_vote_remove)!
		}
		'PRESENCE_UPDATE' {
			listener.forward[PresenceUpdateEvent](dispatch, listener.events.on_presence_update)!
		}
		'STAGE_INSTANCE_CREATE' {
			listener.forward[StageInstance](dispatch, listener.events.on_stage_instance_create)!
		}
		'STAGE_INSTANCE_UPDATE' {
			listener.forward[StageInstance](dispatch, listener.events.on_stage_instance_update)!
		}
		'STAGE_INSTANCE_DELETE' {
			listener.forward[StageInstance](dispatch, listener.events.on_stage_instance_delete)!
		}
		'SUBSCRIPTION_CREATE' {
			listener.forward[SubscriptionEvent](dispatch, listener.events.on_subscription_create)!
		}
		'SUBSCRIPTION_UPDATE' {
			listener.forward[SubscriptionEvent](dispatch, listener.events.on_subscription_update)!
		}
		'SUBSCRIPTION_DELETE' {
			listener.forward[SubscriptionEvent](dispatch, listener.events.on_subscription_delete)!
		}
		'TYPING_START' {
			listener.forward[TypingStartEvent](dispatch, listener.events.on_typing_start)!
		}
		'USER_UPDATE' { listener.handle_user_update(dispatch)! }
		'VOICE_CHANNEL_EFFECT_SEND' {
			listener.forward[VoiceChannelEffectSendEvent](dispatch, listener.events.on_voice_channel_effect_send)!
		}
		'VOICE_STATE_UPDATE' { listener.handle_voice_state_update(dispatch)! }
		'VOICE_SERVER_UPDATE' {
			listener.forward[VoiceServerEvent](dispatch, listener.events.on_voice_server_update)!
		}
		'WEBHOOKS_UPDATE' {
			listener.forward[WebhooksUpdateEvent](dispatch, listener.events.on_webhooks_update)!
		}
		else {}
	}
}

fn (mut listener GatewayClientListener) handle_ready_event(dispatch GatewayDispatch) ! {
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

fn (mut listener GatewayClientListener) handle_resumed_event(dispatch GatewayDispatch) {
	listener.gateway.set_state(.ready)
	listener.gateway.reconnect_attempt = 0
	listener.emit_debug('Session RESUMED (seq: ${listener.gateway.get_sequence()})')
	if listener.events.on_resumed.len > 0 {
		resumed := dispatch.decode[ResumedEvent]() or { ResumedEvent{} }
		listener.dispatch_event(listener.events.on_resumed, resumed)
	}
}

fn (mut listener GatewayClientListener) handle_channel_upsert(dispatch GatewayDispatch) ! {
	mut ch := dispatch.decode[Channel]()!
	ch.client = listener.gateway.client
	listener.gateway.client.channels.cache.set(ch.id, ch)
	if dispatch.event == 'CHANNEL_CREATE' {
		listener.dispatch_event(listener.events.on_channel_create, ch)
	} else {
		listener.dispatch_event(listener.events.on_channel_update, ch)
	}
}

fn (mut listener GatewayClientListener) handle_channel_delete(dispatch GatewayDispatch) ! {
	mut ch := dispatch.decode[Channel]()!
	ch.client = listener.gateway.client
	listener.gateway.client.channels.cache.delete(ch.id)
	listener.dispatch_event(listener.events.on_channel_delete, ch)
}

fn (mut listener GatewayClientListener) handle_thread_upsert(dispatch GatewayDispatch, is_create bool) ! {
	mut ev := dispatch.decode[Channel]()!
	ev.client = listener.gateway.client
	listener.gateway.client.channels.cache.set(ev.id, ev)
	if is_create {
		listener.dispatch_event(listener.events.on_thread_create, ev)
	} else {
		listener.dispatch_event(listener.events.on_thread_update, ev)
	}
}

fn (mut listener GatewayClientListener) handle_thread_delete(dispatch GatewayDispatch) ! {
	ev := dispatch.decode[ThreadDeleteEvent]()!
	listener.gateway.client.channels.cache.delete(ev.id)
	listener.dispatch_event(listener.events.on_thread_delete, ev)
}

fn (mut listener GatewayClientListener) handle_thread_list_sync(dispatch GatewayDispatch) ! {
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

fn (mut listener GatewayClientListener) handle_guild_create(dispatch GatewayDispatch) ! {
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

fn (mut listener GatewayClientListener) handle_guild_update(dispatch GatewayDispatch) ! {
	mut guild := dispatch.decode[Guild]()!
	if existing := listener.gateway.client.guilds.cache.get(guild.id) {
		guild.merge_cached_state(existing)
	}
	guild.bind(listener.gateway.client)
	listener.gateway.client.guilds.cache.set(guild.id, guild)
	listener.dispatch_event(listener.events.on_guild_update, guild)
}

fn (mut listener GatewayClientListener) handle_guild_delete(dispatch GatewayDispatch) ! {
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

fn (mut listener GatewayClientListener) handle_guild_emojis_update(dispatch GatewayDispatch) ! {
	ev := dispatch.decode[GuildEmojisUpdateEvent]()!
	if mut guild := listener.gateway.client.guilds.cache.get(ev.guild_id) {
		guild.emojis = ev.emojis
		listener.gateway.client.guilds.cache.set(ev.guild_id, guild)
	}
	listener.dispatch_event(listener.events.on_guild_emojis_update, ev)
}

fn (mut listener GatewayClientListener) handle_guild_stickers_update(dispatch GatewayDispatch) ! {
	ev := dispatch.decode[GuildStickersUpdateEvent]()!
	if mut guild := listener.gateway.client.guilds.cache.get(ev.guild_id) {
		guild.stickers = ev.stickers
		listener.gateway.client.guilds.cache.set(ev.guild_id, guild)
	}
	listener.dispatch_event(listener.events.on_guild_stickers_update, ev)
}

fn (mut listener GatewayClientListener) handle_guild_member_add(dispatch GatewayDispatch) ! {
	gm := dispatch.decode[GuildMember]()!
	if guild_id := gm.guild_id {
		listener.gateway.client.guilds.upsert_member(guild_id, gm)
	}
	listener.dispatch_event(listener.events.on_guild_member_add, gm)
}

fn (mut listener GatewayClientListener) handle_guild_member_update(dispatch GatewayDispatch) ! {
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

fn (mut listener GatewayClientListener) handle_guild_member_remove(dispatch GatewayDispatch) ! {
	ev := dispatch.decode[GuildMemberRemoveEvent]()!
	listener.gateway.client.users.upsert(ev.user)
	listener.gateway.client.guilds.delete_member(ev.guild_id, ev.user.id)
	listener.dispatch_event(listener.events.on_guild_member_remove, ev)
}

fn (mut listener GatewayClientListener) handle_guild_members_chunk(dispatch GatewayDispatch) ! {
	ev := dispatch.decode[GuildMembersChunkEvent]()!
	for member in ev.members {
		listener.gateway.client.guilds.upsert_member(ev.guild_id, member)
	}
	listener.dispatch_event(listener.events.on_guild_members_chunk, ev)
}

fn (mut listener GatewayClientListener) handle_guild_role_upsert(dispatch GatewayDispatch) ! {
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

fn (mut listener GatewayClientListener) handle_guild_role_delete(dispatch GatewayDispatch) ! {
	role_event := dispatch.decode[GuildRoleDeleteEvent]()!
	if mut guild := listener.gateway.client.guilds.cache.get(role_event.guild_id) {
		guild.remove_role(role_event.role_id)
		listener.gateway.client.guilds.cache.set(role_event.guild_id, guild)
	}
	listener.dispatch_event(listener.events.on_guild_role_delete, role_event)
}

fn (mut listener GatewayClientListener) handle_interaction_create(dispatch GatewayDispatch) ! {
	mut patched_dispatch := dispatch
	mut root := patched_dispatch.data.as_map()

	if data_any := root['data'] {
		mut data_map := data_any.as_map().clone()
		if id_any := data_map['id'] {
			// Normalize int/i64/u64/f64 to string inside the json2.Any map
			id_str := match id_any {
				string { id_any }
				i64, u64, int { id_any.str() }
				f64 { u64(id_any).str() }
				else { id_any.str() }
			}
			data_map['id'] = json2.Any(id_str)
			root['data'] = json2.Any(data_map)
			patched_dispatch.data = json2.Any(root)
		}
	}

	// 2. Now decode works even when button interactions send `data.id` as an int!
	mut interaction := patched_dispatch.decode[InteractionCreateEvent]()!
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

	mut target_msg_id := ''
	if msg := interaction.message {
		if deep_interaction := msg.interaction_metadata {
			target_msg_id = deep_interaction.id
		} else {
			target_msg_id = msg.id
		}
	}

	if target_msg_id != '' {
		if collector := listener.gateway.client.components.cache.get(target_msg_id) {
			collector.end_events_mtx.lock()
			is_stopped := collector.stopped
			collector.end_events_mtx.@unlock()

			if !is_stopped {
				collector.collect_events_mtx.lock()
				callbacks := collector.collect_events.clone()
				collector.collect_events_mtx.@unlock()

				for cb in callbacks {
					spawn fn (cb ComponentsCollectorFunction, ix discord.InteractionCreateEvent) {
						cb(ix) or { eprintln('[components] collector callback error: ${err}') }
					}(cb, interaction)
				}
			}
		}
	}

	listener.dispatch_event(listener.events.on_interaction_create, interaction)
}

fn (mut listener GatewayClientListener) handle_message_create(dispatch GatewayDispatch) ! {
	mut msg := dispatch.decode[Message]()!
	msg.client = listener.gateway.client
	listener.gateway.client.users.upsert(msg.author)
	listener.dispatch_event(listener.events.on_message_create, msg)
}

fn (mut listener GatewayClientListener) handle_message_update(dispatch GatewayDispatch) ! {
	if listener.events.on_message_update.len > 0 {
		mut msg := dispatch.decode[Message]()!
		msg.client = listener.gateway.client
		listener.dispatch_event(listener.events.on_message_update, msg)
	}
}

fn (mut listener GatewayClientListener) handle_user_update(dispatch GatewayDispatch) ! {
	user := dispatch.decode[User]()!
	listener.gateway.client.users.upsert(user)
	listener.dispatch_event(listener.events.on_user_update, user)
}

fn (mut listener GatewayClientListener) handle_voice_state_update(dispatch GatewayDispatch) ! {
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
