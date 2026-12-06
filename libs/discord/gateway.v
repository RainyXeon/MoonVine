module discord

import x.json2
import net.http
import net.websocket
import time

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
}

pub fn (this GatewayClient) ping() i64 {
	return this.heartbeat_tracker.latency_ms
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

@[heap]
pub struct GatewayClientListener {
pub mut:
	gateway     &GatewayClient
	events      GatewayEvents
	on_dispatch ?GatewayDispatchHandler
	last_error  ?GatewayError
}

pub fn new_gateway_listener(gateway &GatewayClient, on_dispatch ?GatewayDispatchHandler) &GatewayClientListener {
	return &GatewayClientListener{
		gateway:     gateway
		on_dispatch: on_dispatch
	}
}

fn (mut listener GatewayClientListener) emit_error(err GatewayError) {
	if err.code == 1000 && listener.last_error != none {
		return
	}
	listener.last_error = err
	if handler := listener.events.on_error {
		handler(err)
	}
}

fn (mut listener GatewayClientListener) emit_dispatch(dispatch GatewayDispatch) ! {
	match dispatch.event {
		'READY' {
			ready := dispatch.decode[ReadyEvent]()!
			listener.gateway.session_id = ready.session_id
			listener.gateway.resume_gateway_url = ready.resume_gateway_url
			listener.gateway.state = .ready
			listener.gateway.reconnect_attempt = 0
			listener.gateway.client.users.me.cache = ready.user
			listener.gateway.client.users.upsert(ready.user)
			listener.emit_debug('Session READY (session_id: ${ready.session_id}, guilds: ${ready.guilds.len})')
			if handler := listener.events.on_ready {
				handler(ready)
			}
		}
		'RESUMED' {
			listener.gateway.state = .ready
			listener.gateway.reconnect_attempt = 0
			listener.emit_debug('Session RESUMED (seq: ${listener.gateway.last_sequence})')
			if handler := listener.events.on_resumed {
				resumed := dispatch.decode[ResumedEvent]() or { ResumedEvent{} }
				handler(resumed)
			}
		}
		'RATE_LIMITED' {
			if handler := listener.events.on_rate_limited {
				handler(dispatch.decode[RateLimitedEvent]()!)
			}
		}
		'APPLICATION_COMMAND_PERMISSIONS_UPDATE' {
			if handler := listener.events.on_application_command_permissions_update {
				handler(dispatch.decode[ApplicationCommandPermissionsUpdateEvent]()!)
			}
		}
		'AUTO_MODERATION_RULE_CREATE' {
			if handler := listener.events.on_auto_moderation_rule_create {
				handler(dispatch.decode[AutoModerationRule]()!)
			}
		}
		'AUTO_MODERATION_RULE_UPDATE' {
			if handler := listener.events.on_auto_moderation_rule_update {
				handler(dispatch.decode[AutoModerationRule]()!)
			}
		}
		'AUTO_MODERATION_RULE_DELETE' {
			if handler := listener.events.on_auto_moderation_rule_delete {
				handler(dispatch.decode[AutoModerationRule]()!)
			}
		}
		'AUTO_MODERATION_ACTION_EXECUTION' {
			if handler := listener.events.on_auto_moderation_action_execution {
				handler(dispatch.decode[AutoModerationActionExecutionEvent]()!)
			}
		}
		'CHANNEL_CREATE', 'CHANNEL_UPDATE' {
			mut ch := dispatch.decode[Channel]()!
			ch.client = listener.gateway.client
			listener.gateway.client.channels.cache.set(ch.id, ch)

			if dispatch.event == 'CHANNEL_CREATE' {
				if handler := listener.events.on_channel_create {
					handler(ch)
				}
			} else {
				if handler := listener.events.on_channel_update {
					handler(ch)
				}
			}
		}
		'CHANNEL_DELETE' {
			mut ch := dispatch.decode[Channel]()!
			ch.client = listener.gateway.client
			listener.gateway.client.channels.cache.delete(ch.id)

			if handler := listener.events.on_channel_delete {
				handler(ch)
			}
		}
		'CHANNEL_INFO' {
			if handler := listener.events.on_channel_info {
				handler(dispatch.decode[ChannelInfoEvent]()!)
			}
		}
		'CHANNEL_PINS_UPDATE' {
			if handler := listener.events.on_channel_pins_update {
				handler(dispatch.decode[ChannelPinsUpdateEvent]()!)
			}
		}
		'THREAD_CREATE' {
			if handler := listener.events.on_thread_create {
				handler(dispatch.decode[ThreadCreateEvent]()!)
			}
		}
		'THREAD_UPDATE' {
			if handler := listener.events.on_thread_update {
				handler(dispatch.decode[ThreadUpdateEvent]()!)
			}
		}
		'THREAD_DELETE' {
			if handler := listener.events.on_thread_delete {
				handler(dispatch.decode[ThreadDeleteEvent]()!)
			}
		}
		'THREAD_LIST_SYNC' {
			if handler := listener.events.on_thread_list_sync {
				handler(dispatch.decode[ThreadListSyncEvent]()!)
			}
		}
		'THREAD_MEMBER_UPDATE' {
			if handler := listener.events.on_thread_member_update {
				handler(dispatch.decode[ThreadMemberUpdateEvent]()!)
			}
		}
		'THREAD_MEMBERS_UPDATE' {
			if handler := listener.events.on_thread_members_update {
				handler(dispatch.decode[ThreadMembersUpdateEvent]()!)
			}
		}
		'ENTITLEMENT_CREATE' {
			if handler := listener.events.on_entitlement_create {
				handler(dispatch.decode[Entitlement]()!)
			}
		}
		'ENTITLEMENT_UPDATE' {
			if handler := listener.events.on_entitlement_update {
				handler(dispatch.decode[Entitlement]()!)
			}
		}
		'ENTITLEMENT_DELETE' {
			if handler := listener.events.on_entitlement_delete {
				handler(dispatch.decode[Entitlement]()!)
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

			if handler := listener.events.on_guild_create {
				handler(guild)
			}
		}
		'GUILD_UPDATE' {
			mut guild := dispatch.decode[Guild]()!
			if existing := listener.gateway.client.guilds.cache.get(guild.id) {
				guild.merge_cached_state(existing)
			}
			guild.bind(listener.gateway.client)
			listener.gateway.client.guilds.cache.set(guild.id, guild)

			if handler := listener.events.on_guild_update {
				handler(guild)
			}
		}
		'GUILD_DELETE' {
			deleted := dispatch.decode[GuildDeleteEvent]()!
			if deleted.unavailable or { false } {
				if mut existing := listener.gateway.client.guilds.cache.get(deleted.id) {
					existing.unavailable = true
					listener.gateway.client.guilds.cache.set(deleted.id, existing)
				}
			} else {
				listener.gateway.client.guilds.cache.delete(deleted.id)
				listener.gateway.client.channels.delete_by_guild(deleted.id)
				listener.gateway.client.guilds.delete_members_by_guild(deleted.id)
			}

			if handler := listener.events.on_guild_delete {
				handler(deleted)
			}
		}
		'GUILD_AUDIT_LOG_ENTRY_CREATE' {
			if handler := listener.events.on_guild_audit_log_entry_create {
				handler(dispatch.decode[GuildAuditLogEntryCreateEvent]()!)
			}
		}
		'GUILD_BAN_ADD' {
			if handler := listener.events.on_guild_ban_add {
				handler(dispatch.decode[GuildBanEvent]()!)
			}
		}
		'GUILD_BAN_REMOVE' {
			if handler := listener.events.on_guild_ban_remove {
				handler(dispatch.decode[GuildBanEvent]()!)
			}
		}
		'GUILD_EMOJIS_UPDATE' {
			ev := dispatch.decode[GuildEmojisUpdateEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(ev.guild_id) {
				guild.emojis = ev.emojis
				listener.gateway.client.guilds.cache.set(ev.guild_id, guild)
			}

			if handler := listener.events.on_guild_emojis_update {
				handler(ev)
			}
		}
		'GUILD_STICKERS_UPDATE' {
			ev := dispatch.decode[GuildStickersUpdateEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(ev.guild_id) {
				guild.stickers = ev.stickers
				listener.gateway.client.guilds.cache.set(ev.guild_id, guild)
			}

			if handler := listener.events.on_guild_stickers_update {
				handler(ev)
			}
		}
		'GUILD_INTEGRATIONS_UPDATE' {
			if handler := listener.events.on_guild_integrations_update {
				handler(dispatch.decode[GuildIntegrationsUpdateEvent]()!)
			}
		}
		// 'GUILD_MEMBER_ADD' {
		// 	mut gm := dispatch.decode[GuildMember]()!
		// 	if gm.guild_id != none {
		// 		listener.gateway.client.guilds.upsert_member(gm.guild_id, gm)
		// 	}

		// 	if handler := listener.events.on_guild_member_add {
		// 		handler(gm)
		// 	}
		// }

		'GUILD_MEMBER_ADD' {
			gm := dispatch.decode[GuildMember]()!
			if guild_id := gm.guild_id {
				listener.gateway.client.guilds.upsert_member(guild_id, gm)
			}

			if handler := listener.events.on_guild_member_add {
				handler(gm)
			}
		}
		'GUILD_MEMBER_UPDATE' {
			mut gm := dispatch.decode[GuildMemberUpdateEvent]()!
			gm.bind(listener.gateway.client)
			listener.gateway.client.users.upsert(gm.user)
			// Merge partial update onto existing cached GuildMember (preserving deaf/mute if omitted)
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

			if handler := listener.events.on_guild_member_update {
				handler(gm)
			}
		}
		'GUILD_MEMBER_REMOVE' {
			ev := dispatch.decode[GuildMemberRemoveEvent]()!
			listener.gateway.client.users.upsert(ev.user)
			listener.gateway.client.guilds.delete_member(ev.guild_id, ev.user.id)

			if handler := listener.events.on_guild_member_remove {
				handler(ev)
			}
		}
		'GUILD_MEMBERS_CHUNK' {
			ev := dispatch.decode[GuildMembersChunkEvent]()!
			for member in ev.members {
				listener.gateway.client.guilds.upsert_member(ev.guild_id, member)
			}

			if handler := listener.events.on_guild_members_chunk {
				handler(ev)
			}
		}
		'GUILD_ROLE_CREATE', 'GUILD_ROLE_UPDATE' {
			role_event := dispatch.decode[GuildRoleEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(role_event.guild_id) {
				guild.upsert_role(role_event.role)
				listener.gateway.client.guilds.cache.set(role_event.guild_id, guild)
			}

			if dispatch.event == 'GUILD_ROLE_CREATE' {
				if handler := listener.events.on_guild_role_create {
					handler(role_event)
				}
			} else {
				if handler := listener.events.on_guild_role_update {
					handler(role_event)
				}
			}
		}
		'GUILD_ROLE_DELETE' {
			role_event := dispatch.decode[GuildRoleDeleteEvent]()!
			if mut guild := listener.gateway.client.guilds.cache.get(role_event.guild_id) {
				guild.remove_role(role_event.role_id)
				listener.gateway.client.guilds.cache.set(role_event.guild_id, guild)
			}

			if handler := listener.events.on_guild_role_delete {
				handler(role_event)
			}
		}
		'GUILD_SCHEDULED_EVENT_CREATE' {
			if handler := listener.events.on_guild_scheduled_event_create {
				handler(dispatch.decode[GuildScheduledEvent]()!)
			}
		}
		'GUILD_SCHEDULED_EVENT_UPDATE' {
			if handler := listener.events.on_guild_scheduled_event_update {
				handler(dispatch.decode[GuildScheduledEvent]()!)
			}
		}
		'GUILD_SCHEDULED_EVENT_DELETE' {
			if handler := listener.events.on_guild_scheduled_event_delete {
				handler(dispatch.decode[GuildScheduledEvent]()!)
			}
		}
		'GUILD_SCHEDULED_EVENT_USER_ADD' {
			if handler := listener.events.on_guild_scheduled_event_user_add {
				handler(dispatch.decode[GuildScheduledEventUserAddEvent]()!)
			}
		}
		'GUILD_SCHEDULED_EVENT_USER_REMOVE' {
			if handler := listener.events.on_guild_scheduled_event_user_remove {
				handler(dispatch.decode[GuildScheduledEventUserRemoveEvent]()!)
			}
		}
		'GUILD_SOUNDBOARD_SOUND_CREATE' {
			if handler := listener.events.on_guild_soundboard_sound_create {
				handler(dispatch.decode[SoundboardSound]()!)
			}
		}
		'GUILD_SOUNDBOARD_SOUND_UPDATE' {
			if handler := listener.events.on_guild_soundboard_sound_update {
				handler(dispatch.decode[SoundboardSound]()!)
			}
		}
		'GUILD_SOUNDBOARD_SOUND_DELETE' {
			if handler := listener.events.on_guild_soundboard_sound_delete {
				handler(dispatch.decode[GuildSoundboardSoundDeleteEvent]()!)
			}
		}
		'GUILD_SOUNDBOARD_SOUNDS_UPDATE', 'SOUNDBOARD_SOUNDS_UPDATE' {
			if handler := listener.events.on_guild_soundboard_sounds_update {
				handler(dispatch.decode[SoundboardSoundsUpdateEvent]()!)
			}
		}
		'INTEGRATION_CREATE' {
			if handler := listener.events.on_integration_create {
				handler(dispatch.decode[IntegrationCreateUpdateEvent]()!)
			}
		}
		'INTEGRATION_UPDATE' {
			if handler := listener.events.on_integration_update {
				handler(dispatch.decode[IntegrationCreateUpdateEvent]()!)
			}
		}
		'INTEGRATION_DELETE' {
			if handler := listener.events.on_integration_delete {
				handler(dispatch.decode[IntegrationEvent]()!)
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

			if handler := listener.events.on_interaction_create {
				handler(interaction)
			}
		}
		'INVITE_CREATE' {
			if handler := listener.events.on_invite_create {
				handler(dispatch.decode[InviteCreateEvent]()!)
			}
		}
		'INVITE_DELETE' {
			if handler := listener.events.on_invite_delete {
				handler(dispatch.decode[InviteDeleteEvent]()!)
			}
		}
		'MESSAGE_CREATE' {
			mut msg := dispatch.decode[Message]()!
			msg.client = listener.gateway.client
			listener.gateway.client.users.upsert(msg.author)

			if handler := listener.events.on_message_create {
				handler(msg)
			}
		}
		'MESSAGE_UPDATE' {
			if handler := listener.events.on_message_update {
				mut msg := dispatch.decode[Message]()!
				msg.client = listener.gateway.client
				handler(msg)
			}
		}
		'MESSAGE_DELETE' {
			if handler := listener.events.on_message_delete {
				handler(dispatch.decode[MessageDeleteEvent]()!)
			}
		}
		'MESSAGE_DELETE_BULK' {
			if handler := listener.events.on_message_delete_bulk {
				handler(dispatch.decode[MessageDeleteBulkEvent]()!)
			}
		}
		'MESSAGE_REACTION_ADD' {
			if handler := listener.events.on_message_reaction_add {
				handler(dispatch.decode[MessageReactionEvent]()!)
			}
		}
		'MESSAGE_REACTION_REMOVE' {
			if handler := listener.events.on_message_reaction_remove {
				handler(dispatch.decode[MessageReactionRemoveEvent]()!)
			}
		}
		'MESSAGE_REACTION_REMOVE_ALL' {
			if handler := listener.events.on_message_reaction_remove_all {
				handler(dispatch.decode[MessageReactionRemoveAllEvent]()!)
			}
		}
		'MESSAGE_REACTION_REMOVE_EMOJI' {
			if handler := listener.events.on_message_reaction_remove_emoji {
				handler(dispatch.decode[MessageReactionRemoveEmojiEvent]()!)
			}
		}
		'MESSAGE_POLL_VOTE_ADD' {
			if handler := listener.events.on_message_poll_vote_add {
				handler(dispatch.decode[MessagePollVoteEvent]()!)
			}
		}
		'MESSAGE_POLL_VOTE_REMOVE' {
			if handler := listener.events.on_message_poll_vote_remove {
				handler(dispatch.decode[MessagePollVoteRemoveEvent]()!)
			}
		}
		'PRESENCE_UPDATE' {
			if handler := listener.events.on_presence_update {
				handler(dispatch.decode[PresenceUpdateEvent]()!)
			}
		}
		'STAGE_INSTANCE_CREATE' {
			if handler := listener.events.on_stage_instance_create {
				handler(dispatch.decode[StageInstance]()!)
			}
		}
		'STAGE_INSTANCE_UPDATE' {
			if handler := listener.events.on_stage_instance_update {
				handler(dispatch.decode[StageInstance]()!)
			}
		}
		'STAGE_INSTANCE_DELETE' {
			if handler := listener.events.on_stage_instance_delete {
				handler(dispatch.decode[StageInstance]()!)
			}
		}
		'SUBSCRIPTION_CREATE' {
			if handler := listener.events.on_subscription_create {
				handler(dispatch.decode[SubscriptionEvent]()!)
			}
		}
		'SUBSCRIPTION_UPDATE' {
			if handler := listener.events.on_subscription_update {
				handler(dispatch.decode[SubscriptionEvent]()!)
			}
		}
		'SUBSCRIPTION_DELETE' {
			if handler := listener.events.on_subscription_delete {
				handler(dispatch.decode[SubscriptionEvent]()!)
			}
		}
		'TYPING_START' {
			if handler := listener.events.on_typing_start {
				handler(dispatch.decode[TypingStartEvent]()!)
			}
		}
		'USER_UPDATE' {
			user := dispatch.decode[User]()!
			listener.gateway.client.users.upsert(user)

			if handler := listener.events.on_user_update {
				handler(user)
			}
		}
		'VOICE_CHANNEL_EFFECT_SEND' {
			if handler := listener.events.on_voice_channel_effect_send {
				handler(dispatch.decode[VoiceChannelEffectSendEvent]()!)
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

			if handler := listener.events.on_voice_state_update {
				handler(vs)
			}
		}
		'VOICE_SERVER_UPDATE' {
			if handler := listener.events.on_voice_server_update {
				handler(dispatch.decode[VoiceServerEvent]()!)
			}
		}
		'WEBHOOKS_UPDATE' {
			if handler := listener.events.on_webhooks_update {
				handler(dispatch.decode[WebhooksUpdateEvent]()!)
			}
		}
		else {}
	}

	if handler := listener.events.on_raw_dispatch {
		handler(dispatch)!
	}
	if handler := listener.on_dispatch {
		handler(dispatch)!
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
		listener.gateway.last_sequence = sequence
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
			listener.gateway.heartbeat_interval = interval
			listener.gateway.heartbeat_tracker.start(interval)!
			is_resuming := listener.gateway.session_id != ''
			listener.gateway.state = if is_resuming {
				.resuming
			} else {
				.identifying
			}
			listener.emit_debug('<- Received OP 10 HELLO (heartbeat_interval: ${interval}ms)')
			send_desc := if is_resuming {
				'OP 6 RESUME (session_id: ${listener.gateway.session_id}, seq: ${listener.gateway.last_sequence})'
			} else {
				'OP 2 IDENTIFY (intents: ${listener.gateway.intents})'
			}
			listener.emit_debug('-> Sending ${send_desc}')
			identify_or_resume := if listener.gateway.session_id != '' {
				gateway_resume_payload(listener.gateway.client.token, listener.gateway.session_id,
					listener.gateway.last_sequence)
			} else {
				gateway_identify_payload(listener.gateway.client.token, listener.gateway.intents,
					listener.gateway.identify_properties)
			}
			ws.write_string(identify_or_resume)!
		}
		1 {
			listener.emit_debug('<- Received server-requested heartbeat (OP 1)')
			if listener.gateway.heartbeat_tracker.awaiting_ack {
				listener.gateway.state = .reconnecting
				listener.emit_error(GatewayError{
					message: 'Gateway missed a heartbeat ACK'
				})
				return error('Gateway missed a heartbeat ACK')
			}
			listener.emit_debug('-> Sending OP 1 Heartbeat (seq: ${listener.gateway.last_sequence})')
			ws.write_string(gateway_heartbeat_payload(listener.gateway.last_sequence))!
			listener.gateway.heartbeat_tracker.mark_sent(time.now().unix_milli())
		}
		11 {
			listener.gateway.heartbeat_tracker.acknowledge(time.now().unix_milli())
			listener.emit_debug('<- Received Heartbeat ACK (OP 11) — latency: ${listener.gateway.heartbeat_tracker.latency_ms}ms')
			if handler := listener.events.on_heartbeat_ack {
				handler(listener.gateway.heartbeat_tracker.latency_ms)
			}
		}
		3 {
			presence := json2.decode[PresenceUpdateParams](payload.d.json_str()) or {
				println('a')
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
			listener.gateway.state = .reconnecting
			listener.emit_debug('<- Received OP 7 Reconnect from Discord')
			listener.emit_reconnect(listener.gateway.session_id != '')
			listener.emit_error(GatewayError{
				message: 'Gateway requested reconnect'
			})
			return error('Gateway requested reconnect')
		}
		9 {
			listener.gateway.state = .reconnecting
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
	if listener.gateway.state != .ready {
		return error('GATEWAY_NOT_READY')
	}
	if isnil(listener.gateway.client.ws) || listener.gateway.client.ws.get_state() != .open {
		return error('GATEWAY_WEBSOCKET_NOT_CONNECTED')
	}
	listener.emit_debug('-> Sending OP 3 Presence Update (status: ${presence.status.str()}, activities: ${presence.activities.len}, afk: ${presence.afk})')
	listener.gateway.client.ws.write_string(gateway_presence_payload(presence))!
	listener.gateway.last_presence = presence
}

pub fn (mut this Client) set_presence(presence PresenceUpdateParams) ! {
	if isnil(this.gateway) {
		return error('GATEWAY_NOT_CONNECTED')
	}
	this.gateway.listener.set_presence(presence)!
}

pub fn (mut listener GatewayClientListener) heartbeat(mut ws websocket.Client, now_ms i64) ! {
	before_sent := listener.gateway.heartbeat_tracker.last_heartbeat_at
	listener.gateway.heartbeat_tracker.heartbeat(mut ws, listener.gateway.last_sequence, now_ms) or {
		listener.emit_debug('!! Heartbeat failed: ${err}')
		return err
	}
	if listener.gateway.heartbeat_tracker.last_heartbeat_at != before_sent {
		listener.emit_debug('-> Sending OP 1 Heartbeat (seq: ${listener.gateway.last_sequence})')
	}
}

pub fn (mut listener GatewayClientListener) connect(gateway_url string) !&websocket.Client {
	if listener.gateway.client.token.len == 0 {
		return error('BOT_TOKEN_NOT_FOUND')
	}
	url := gateway_url.trim_right('/')
	listener.emit_debug('Connecting to Gateway: ${url}/?v=10&encoding=json')
	if listener.gateway.state == .reconnecting {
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
	listener.gateway.state = .awaiting_hello
	listener.emit_debug('WebSocket connected; awaiting OP 10 HELLO')
	return ws
}

fn (mut listener GatewayClientListener) emit_debug(msg string) {
	formatted := if msg.starts_with('[Gateway]: ') { msg } else { '[Gateway]: ${msg}' }
	if handler := listener.events.on_debug {
		handler(GatewayDebugEvent{
			message: formatted
		})
		return
	}
	if !isnil(listener.gateway) && !isnil(listener.gateway.client) {
		listener.gateway.client.emit_debug(formatted)
	}
}

fn (mut listener GatewayClientListener) emit_disconnect(code int, reason string, resumable bool) {
	if handler := listener.events.on_disconnect {
		handler(GatewayDisconnectEvent{
			code:      code
			reason:    reason
			resumable: resumable
		})
	}
}

fn (mut listener GatewayClientListener) emit_reconnect(resuming bool) {
	listener.gateway.reconnect_attempt++
	if handler := listener.events.on_reconnect {
		handler(GatewayReconnectEvent{
			attempt:    listener.gateway.reconnect_attempt
			resuming:   resuming
			session_id: listener.gateway.session_id
		})
	}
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
}

pub fn (mut tracker HeartbeatTracker) start(interval_ms int) ! {
	if interval_ms <= 0 {
		return error('Gateway heartbeat interval must be positive')
	}
	tracker.interval_ms = interval_ms
	tracker.last_heartbeat_at = 0
	tracker.awaiting_ack = false
	tracker.latency_ms = -1
}

pub fn (tracker HeartbeatTracker) heartbeat_due(now_ms i64) bool {
	return tracker.interval_ms > 0 && (tracker.last_heartbeat_at == 0
		|| now_ms - tracker.last_heartbeat_at >= tracker.interval_ms)
}

pub fn (mut tracker HeartbeatTracker) mark_sent(now_ms i64) {
	tracker.last_heartbeat_at = now_ms
	tracker.awaiting_ack = true
}

pub fn (mut tracker HeartbeatTracker) acknowledge(now_ms i64) {
	if tracker.last_heartbeat_at > 0 {
		tracker.latency_ms = now_ms - tracker.last_heartbeat_at
	}
	tracker.awaiting_ack = false
}

pub fn (mut tracker HeartbeatTracker) heartbeat(mut ws websocket.Client, sequence ?int, now_ms i64) ! {
	if !tracker.heartbeat_due(now_ms) {
		return
	}
	if tracker.awaiting_ack {
		return error('Gateway heartbeat ACK was not received before the next heartbeat')
	}
	ws.write_string(gateway_heartbeat_payload(sequence))!
	tracker.mark_sent(now_ms)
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
	listener.gateway.state = if fatal { .closed } else { .reconnecting }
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
