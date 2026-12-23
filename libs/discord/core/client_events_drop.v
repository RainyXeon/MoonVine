module core

fn normalize_event_field(name string) string {
	trimmed := name.trim_space().to_lower()
	if trimmed == '' {
		return ''
	}
	return if trimmed.starts_with('on_') { trimmed } else { 'on_${trimmed}' }
}

fn delete_at_and_shrink[T](mut items []T, idx int) {
	items.delete(idx)
	if items.len == 0 {
		items = []T{}
	}
}

fn (mut this Client) lock_events() {
	this.events_mutex.@lock()
}

fn (mut this Client) finish_record_listener(field_name string) {
	id := this.next_listener_id
	this.next_listener_id++
	this.last_listener = id
	this.listener_ids[field_name] << id
	snapshot := this.events
	gw := this.gateway
	this.events_mutex.unlock()

	sync_listener_events(gw, snapshot)
}

fn sync_listener_events(gw &GatewayClient, snapshot GatewayEvents) {
	if isnil(gw) || isnil(gw.listener) {
		return
	}
	mut listener := gw.listener
	listener.events_mutex.@lock()
	listener.events = snapshot
	listener.events_mutex.unlock()
}

// sync_gateway_events pushes the client's current event handlers to the active gateway listener.
pub fn (mut this Client) sync_gateway_events() {
	this.events_mutex.rlock()
	snapshot := this.events
	gw := this.gateway
	this.events_mutex.runlock()
	sync_listener_events(gw, snapshot)
}

// last_listener_id returns the listener ID assigned to the most recent on_* registration.
pub fn (mut this Client) last_listener_id() u64 {
	this.events_mutex.rlock()
	defer {
		this.events_mutex.runlock()
	}
	return this.last_listener
}

// drop_listener removes the single listener matching id from both client and active gateway listener.
pub fn (mut this Client) drop_listener(id u64) bool {
	if id == 0 {
		return false
	}
	this.events_mutex.@lock()
	mut target_field := ''
	mut target_idx := -1
	for field_name, ids in this.listener_ids {
		for i, existing in ids {
			if existing == id {
				target_field = field_name
				target_idx = i
				break
			}
		}
		if target_idx >= 0 {
			break
		}
	}
	if target_idx < 0 {
		this.events_mutex.unlock()
		return false
	}

	mut ids := this.listener_ids[target_field]
	ids.delete(target_idx)
	if ids.len == 0 {
		this.listener_ids.delete(target_field)
	} else {
		this.listener_ids[target_field] = ids
	}

	match target_field {
		'on_disconnect' { delete_at_and_shrink(mut this.events.on_disconnect, target_idx) }
		'on_reconnect' { delete_at_and_shrink(mut this.events.on_reconnect, target_idx) }
		'on_debug' { delete_at_and_shrink(mut this.events.on_debug, target_idx) }
		'on_heartbeat_ack' { delete_at_and_shrink(mut this.events.on_heartbeat_ack, target_idx) }
		'on_ready' { delete_at_and_shrink(mut this.events.on_ready, target_idx) }
		'on_resumed' { delete_at_and_shrink(mut this.events.on_resumed, target_idx) }
		'on_rate_limited' { delete_at_and_shrink(mut this.events.on_rate_limited, target_idx) }
		'on_application_command_permissions_update' {
			delete_at_and_shrink(mut this.events.on_application_command_permissions_update, target_idx)
		}
		'on_auto_moderation_rule_create' {
			delete_at_and_shrink(mut this.events.on_auto_moderation_rule_create, target_idx)
		}
		'on_auto_moderation_rule_update' {
			delete_at_and_shrink(mut this.events.on_auto_moderation_rule_update, target_idx)
		}
		'on_auto_moderation_rule_delete' {
			delete_at_and_shrink(mut this.events.on_auto_moderation_rule_delete, target_idx)
		}
		'on_auto_moderation_action_execution' {
			delete_at_and_shrink(mut this.events.on_auto_moderation_action_execution, target_idx)
		}
		'on_channel_create' { delete_at_and_shrink(mut this.events.on_channel_create, target_idx) }
		'on_channel_update' { delete_at_and_shrink(mut this.events.on_channel_update, target_idx) }
		'on_channel_delete' { delete_at_and_shrink(mut this.events.on_channel_delete, target_idx) }
		'on_channel_info' { delete_at_and_shrink(mut this.events.on_channel_info, target_idx) }
		'on_channel_pins_update' {
			delete_at_and_shrink(mut this.events.on_channel_pins_update, target_idx)
		}
		'on_thread_create' { delete_at_and_shrink(mut this.events.on_thread_create, target_idx) }
		'on_thread_update' { delete_at_and_shrink(mut this.events.on_thread_update, target_idx) }
		'on_thread_delete' { delete_at_and_shrink(mut this.events.on_thread_delete, target_idx) }
		'on_thread_list_sync' {
			delete_at_and_shrink(mut this.events.on_thread_list_sync, target_idx)
		}
		'on_thread_member_update' {
			delete_at_and_shrink(mut this.events.on_thread_member_update, target_idx)
		}
		'on_thread_members_update' {
			delete_at_and_shrink(mut this.events.on_thread_members_update, target_idx)
		}
		'on_entitlement_create' {
			delete_at_and_shrink(mut this.events.on_entitlement_create, target_idx)
		}
		'on_entitlement_update' {
			delete_at_and_shrink(mut this.events.on_entitlement_update, target_idx)
		}
		'on_entitlement_delete' {
			delete_at_and_shrink(mut this.events.on_entitlement_delete, target_idx)
		}
		'on_guild_join' { delete_at_and_shrink(mut this.events.on_guild_join, target_idx) }
		'on_guild_create' { delete_at_and_shrink(mut this.events.on_guild_create, target_idx) }
		'on_guild_update' { delete_at_and_shrink(mut this.events.on_guild_update, target_idx) }
		'on_guild_delete' { delete_at_and_shrink(mut this.events.on_guild_delete, target_idx) }
		'on_guild_audit_log_entry_create' {
			delete_at_and_shrink(mut this.events.on_guild_audit_log_entry_create, target_idx)
		}
		'on_guild_ban_add' { delete_at_and_shrink(mut this.events.on_guild_ban_add, target_idx) }
		'on_guild_ban_remove' {
			delete_at_and_shrink(mut this.events.on_guild_ban_remove, target_idx)
		}
		'on_guild_emojis_update' {
			delete_at_and_shrink(mut this.events.on_guild_emojis_update, target_idx)
		}
		'on_guild_stickers_update' {
			delete_at_and_shrink(mut this.events.on_guild_stickers_update, target_idx)
		}
		'on_guild_integrations_update' {
			delete_at_and_shrink(mut this.events.on_guild_integrations_update, target_idx)
		}
		'on_guild_member_add' {
			delete_at_and_shrink(mut this.events.on_guild_member_add, target_idx)
		}
		'on_guild_member_update' {
			delete_at_and_shrink(mut this.events.on_guild_member_update, target_idx)
		}
		'on_guild_member_remove' {
			delete_at_and_shrink(mut this.events.on_guild_member_remove, target_idx)
		}
		'on_guild_members_chunk' {
			delete_at_and_shrink(mut this.events.on_guild_members_chunk, target_idx)
		}
		'on_guild_role_create' {
			delete_at_and_shrink(mut this.events.on_guild_role_create, target_idx)
		}
		'on_guild_role_update' {
			delete_at_and_shrink(mut this.events.on_guild_role_update, target_idx)
		}
		'on_guild_role_delete' {
			delete_at_and_shrink(mut this.events.on_guild_role_delete, target_idx)
		}
		'on_guild_scheduled_event_create' {
			delete_at_and_shrink(mut this.events.on_guild_scheduled_event_create, target_idx)
		}
		'on_guild_scheduled_event_update' {
			delete_at_and_shrink(mut this.events.on_guild_scheduled_event_update, target_idx)
		}
		'on_guild_scheduled_event_delete' {
			delete_at_and_shrink(mut this.events.on_guild_scheduled_event_delete, target_idx)
		}
		'on_guild_scheduled_event_user_add' {
			delete_at_and_shrink(mut this.events.on_guild_scheduled_event_user_add, target_idx)
		}
		'on_guild_scheduled_event_user_remove' {
			delete_at_and_shrink(mut this.events.on_guild_scheduled_event_user_remove, target_idx)
		}
		'on_guild_soundboard_sound_create' {
			delete_at_and_shrink(mut this.events.on_guild_soundboard_sound_create, target_idx)
		}
		'on_guild_soundboard_sound_update' {
			delete_at_and_shrink(mut this.events.on_guild_soundboard_sound_update, target_idx)
		}
		'on_guild_soundboard_sound_delete' {
			delete_at_and_shrink(mut this.events.on_guild_soundboard_sound_delete, target_idx)
		}
		'on_guild_soundboard_sounds_update' {
			delete_at_and_shrink(mut this.events.on_guild_soundboard_sounds_update, target_idx)
		}
		'on_integration_create' {
			delete_at_and_shrink(mut this.events.on_integration_create, target_idx)
		}
		'on_integration_update' {
			delete_at_and_shrink(mut this.events.on_integration_update, target_idx)
		}
		'on_integration_delete' {
			delete_at_and_shrink(mut this.events.on_integration_delete, target_idx)
		}
		'on_interaction_create' {
			delete_at_and_shrink(mut this.events.on_interaction_create, target_idx)
		}
		'on_invite_create' { delete_at_and_shrink(mut this.events.on_invite_create, target_idx) }
		'on_invite_delete' { delete_at_and_shrink(mut this.events.on_invite_delete, target_idx) }
		'on_message_create' { delete_at_and_shrink(mut this.events.on_message_create, target_idx) }
		'on_message_update' { delete_at_and_shrink(mut this.events.on_message_update, target_idx) }
		'on_message_delete' { delete_at_and_shrink(mut this.events.on_message_delete, target_idx) }
		'on_message_delete_bulk' {
			delete_at_and_shrink(mut this.events.on_message_delete_bulk, target_idx)
		}
		'on_message_reaction_add' {
			delete_at_and_shrink(mut this.events.on_message_reaction_add, target_idx)
		}
		'on_message_reaction_remove' {
			delete_at_and_shrink(mut this.events.on_message_reaction_remove, target_idx)
		}
		'on_message_reaction_remove_all' {
			delete_at_and_shrink(mut this.events.on_message_reaction_remove_all, target_idx)
		}
		'on_message_reaction_remove_emoji' {
			delete_at_and_shrink(mut this.events.on_message_reaction_remove_emoji, target_idx)
		}
		'on_message_poll_vote_add' {
			delete_at_and_shrink(mut this.events.on_message_poll_vote_add, target_idx)
		}
		'on_message_poll_vote_remove' {
			delete_at_and_shrink(mut this.events.on_message_poll_vote_remove, target_idx)
		}
		'on_presence_update' {
			delete_at_and_shrink(mut this.events.on_presence_update, target_idx)
		}
		'on_stage_instance_create' {
			delete_at_and_shrink(mut this.events.on_stage_instance_create, target_idx)
		}
		'on_stage_instance_update' {
			delete_at_and_shrink(mut this.events.on_stage_instance_update, target_idx)
		}
		'on_stage_instance_delete' {
			delete_at_and_shrink(mut this.events.on_stage_instance_delete, target_idx)
		}
		'on_subscription_create' {
			delete_at_and_shrink(mut this.events.on_subscription_create, target_idx)
		}
		'on_subscription_update' {
			delete_at_and_shrink(mut this.events.on_subscription_update, target_idx)
		}
		'on_subscription_delete' {
			delete_at_and_shrink(mut this.events.on_subscription_delete, target_idx)
		}
		'on_typing_start' { delete_at_and_shrink(mut this.events.on_typing_start, target_idx) }
		'on_user_update' { delete_at_and_shrink(mut this.events.on_user_update, target_idx) }
		'on_voice_channel_effect_send' {
			delete_at_and_shrink(mut this.events.on_voice_channel_effect_send, target_idx)
		}
		'on_voice_state_update' {
			delete_at_and_shrink(mut this.events.on_voice_state_update, target_idx)
		}
		'on_voice_server_update' {
			delete_at_and_shrink(mut this.events.on_voice_server_update, target_idx)
		}
		'on_webhooks_update' {
			delete_at_and_shrink(mut this.events.on_webhooks_update, target_idx)
		}
		'on_error' { delete_at_and_shrink(mut this.events.on_error, target_idx) }
		'on_raw_dispatch' { delete_at_and_shrink(mut this.events.on_raw_dispatch, target_idx) }
		else {}
	}
	snapshot := this.events
	gw := this.gateway
	this.events_mutex.unlock()

	sync_listener_events(gw, snapshot)
	return true
}

// drop_event erases all listeners registered for event_name (e.g. 'message_create' or 'on_message_create').
pub fn (mut this Client) drop_event(event_name string) bool {
	target_field := normalize_event_field(event_name)
	if target_field == '' {
		return false
	}
	this.events_mutex.@lock()
	match target_field {
		'on_disconnect' { this.events.on_disconnect = []fn (GatewayDisconnectEvent){} }
		'on_reconnect' { this.events.on_reconnect = []fn (GatewayReconnectEvent){} }
		'on_debug' { this.events.on_debug = []fn (GatewayDebugEvent){} }
		'on_heartbeat_ack' { this.events.on_heartbeat_ack = []fn (i64){} }
		'on_ready' { this.events.on_ready = []fn (ReadyEvent){} }
		'on_resumed' { this.events.on_resumed = []fn (ResumedEvent){} }
		'on_rate_limited' { this.events.on_rate_limited = []fn (RateLimitedEvent){} }
		'on_application_command_permissions_update' {
			this.events.on_application_command_permissions_update = []fn (ApplicationCommandPermissionsUpdateEvent){}
		}
		'on_auto_moderation_rule_create' {
			this.events.on_auto_moderation_rule_create = []fn (AutoModerationRule){}
		}
		'on_auto_moderation_rule_update' {
			this.events.on_auto_moderation_rule_update = []fn (AutoModerationRule){}
		}
		'on_auto_moderation_rule_delete' {
			this.events.on_auto_moderation_rule_delete = []fn (AutoModerationRule){}
		}
		'on_auto_moderation_action_execution' {
			this.events.on_auto_moderation_action_execution = []fn (AutoModerationActionExecutionEvent){}
		}
		'on_channel_create' { this.events.on_channel_create = []fn (Channel){} }
		'on_channel_update' { this.events.on_channel_update = []fn (Channel){} }
		'on_channel_delete' { this.events.on_channel_delete = []fn (Channel){} }
		'on_channel_info' { this.events.on_channel_info = []fn (ChannelInfoEvent){} }
		'on_channel_pins_update' {
			this.events.on_channel_pins_update = []fn (ChannelPinsUpdateEvent){}
		}
		'on_thread_create' { this.events.on_thread_create = []fn (Channel){} }
		'on_thread_update' { this.events.on_thread_update = []fn (Channel){} }
		'on_thread_delete' { this.events.on_thread_delete = []fn (ThreadDeleteEvent){} }
		'on_thread_list_sync' { this.events.on_thread_list_sync = []fn (ThreadListSyncEvent){} }
		'on_thread_member_update' {
			this.events.on_thread_member_update = []fn (ThreadMemberUpdateEvent){}
		}
		'on_thread_members_update' {
			this.events.on_thread_members_update = []fn (ThreadMembersUpdateEvent){}
		}
		'on_entitlement_create' { this.events.on_entitlement_create = []fn (Entitlement){} }
		'on_entitlement_update' { this.events.on_entitlement_update = []fn (Entitlement){} }
		'on_entitlement_delete' { this.events.on_entitlement_delete = []fn (Entitlement){} }
		'on_guild_join' { this.events.on_guild_join = []fn (Guild){} }
		'on_guild_create' { this.events.on_guild_create = []fn (Guild){} }
		'on_guild_update' { this.events.on_guild_update = []fn (Guild){} }
		'on_guild_delete' { this.events.on_guild_delete = []fn (GuildDeleteEvent){} }
		'on_guild_audit_log_entry_create' {
			this.events.on_guild_audit_log_entry_create = []fn (GuildAuditLogEntryCreateEvent){}
		}
		'on_guild_ban_add' { this.events.on_guild_ban_add = []fn (GuildBanEvent){} }
		'on_guild_ban_remove' { this.events.on_guild_ban_remove = []fn (GuildBanEvent){} }
		'on_guild_emojis_update' {
			this.events.on_guild_emojis_update = []fn (GuildEmojisUpdateEvent){}
		}
		'on_guild_stickers_update' {
			this.events.on_guild_stickers_update = []fn (GuildStickersUpdateEvent){}
		}
		'on_guild_integrations_update' {
			this.events.on_guild_integrations_update = []fn (GuildIntegrationsUpdateEvent){}
		}
		'on_guild_member_add' { this.events.on_guild_member_add = []fn (GuildMember){} }
		'on_guild_member_update' {
			this.events.on_guild_member_update = []fn (GuildMemberUpdateEvent){}
		}
		'on_guild_member_remove' {
			this.events.on_guild_member_remove = []fn (GuildMemberRemoveEvent){}
		}
		'on_guild_members_chunk' {
			this.events.on_guild_members_chunk = []fn (GuildMembersChunkEvent){}
		}
		'on_guild_role_create' { this.events.on_guild_role_create = []fn (GuildRoleEvent){} }
		'on_guild_role_update' { this.events.on_guild_role_update = []fn (GuildRoleEvent){} }
		'on_guild_role_delete' { this.events.on_guild_role_delete = []fn (GuildRoleDeleteEvent){} }
		'on_guild_scheduled_event_create' {
			this.events.on_guild_scheduled_event_create = []fn (GuildScheduledEvent){}
		}
		'on_guild_scheduled_event_update' {
			this.events.on_guild_scheduled_event_update = []fn (GuildScheduledEvent){}
		}
		'on_guild_scheduled_event_delete' {
			this.events.on_guild_scheduled_event_delete = []fn (GuildScheduledEvent){}
		}
		'on_guild_scheduled_event_user_add' {
			this.events.on_guild_scheduled_event_user_add = []fn (GuildScheduledEventUserAddEvent){}
		}
		'on_guild_scheduled_event_user_remove' {
			this.events.on_guild_scheduled_event_user_remove = []fn (GuildScheduledEventUserRemoveEvent){}
		}
		'on_guild_soundboard_sound_create' {
			this.events.on_guild_soundboard_sound_create = []fn (SoundboardSound){}
		}
		'on_guild_soundboard_sound_update' {
			this.events.on_guild_soundboard_sound_update = []fn (SoundboardSound){}
		}
		'on_guild_soundboard_sound_delete' {
			this.events.on_guild_soundboard_sound_delete = []fn (GuildSoundboardSoundDeleteEvent){}
		}
		'on_guild_soundboard_sounds_update' {
			this.events.on_guild_soundboard_sounds_update = []fn (SoundboardSoundsUpdateEvent){}
		}
		'on_integration_create' {
			this.events.on_integration_create = []fn (IntegrationCreateUpdateEvent){}
		}
		'on_integration_update' {
			this.events.on_integration_update = []fn (IntegrationCreateUpdateEvent){}
		}
		'on_integration_delete' { this.events.on_integration_delete = []fn (IntegrationEvent){} }
		'on_interaction_create' {
			this.events.on_interaction_create = []fn (InteractionCreateEvent){}
		}
		'on_invite_create' { this.events.on_invite_create = []fn (InviteCreateEvent){} }
		'on_invite_delete' { this.events.on_invite_delete = []fn (InviteDeleteEvent){} }
		'on_message_create' { this.events.on_message_create = []fn (Message){} }
		'on_message_update' { this.events.on_message_update = []fn (Message){} }
		'on_message_delete' { this.events.on_message_delete = []fn (MessageDeleteEvent){} }
		'on_message_delete_bulk' {
			this.events.on_message_delete_bulk = []fn (MessageDeleteBulkEvent){}
		}
		'on_message_reaction_add' {
			this.events.on_message_reaction_add = []fn (MessageReactionEvent){}
		}
		'on_message_reaction_remove' {
			this.events.on_message_reaction_remove = []fn (MessageReactionRemoveEvent){}
		}
		'on_message_reaction_remove_all' {
			this.events.on_message_reaction_remove_all = []fn (MessageReactionRemoveAllEvent){}
		}
		'on_message_reaction_remove_emoji' {
			this.events.on_message_reaction_remove_emoji = []fn (MessageReactionRemoveEmojiEvent){}
		}
		'on_message_poll_vote_add' {
			this.events.on_message_poll_vote_add = []fn (MessagePollVoteEvent){}
		}
		'on_message_poll_vote_remove' {
			this.events.on_message_poll_vote_remove = []fn (MessagePollVoteRemoveEvent){}
		}
		'on_presence_update' { this.events.on_presence_update = []fn (PresenceUpdateEvent){} }
		'on_stage_instance_create' { this.events.on_stage_instance_create = []fn (StageInstance){} }
		'on_stage_instance_update' { this.events.on_stage_instance_update = []fn (StageInstance){} }
		'on_stage_instance_delete' { this.events.on_stage_instance_delete = []fn (StageInstance){} }
		'on_subscription_create' { this.events.on_subscription_create = []fn (SubscriptionEvent){} }
		'on_subscription_update' { this.events.on_subscription_update = []fn (SubscriptionEvent){} }
		'on_subscription_delete' { this.events.on_subscription_delete = []fn (SubscriptionEvent){} }
		'on_typing_start' { this.events.on_typing_start = []fn (TypingStartEvent){} }
		'on_user_update' { this.events.on_user_update = []fn (User){} }
		'on_voice_channel_effect_send' {
			this.events.on_voice_channel_effect_send = []fn (VoiceChannelEffectSendEvent){}
		}
		'on_voice_state_update' { this.events.on_voice_state_update = []fn (VoiceStateEvent){} }
		'on_voice_server_update' { this.events.on_voice_server_update = []fn (VoiceServerEvent){} }
		'on_webhooks_update' { this.events.on_webhooks_update = []fn (WebhooksUpdateEvent){} }
		'on_error' { this.events.on_error = []GatewayErrorHandler{} }
		'on_raw_dispatch' { this.events.on_raw_dispatch = []GatewayDispatchHandler{} }
		else {
			this.events_mutex.unlock()
			return false
		}
	}
	this.listener_ids.delete(target_field)
	snapshot := this.events
	gw := this.gateway
	this.events_mutex.unlock()

	sync_listener_events(gw, snapshot)
	return true
}

// drop_all_events erases all registered event listeners from client and active gateway listener.
pub fn (mut this Client) drop_all_events() {
	this.events_mutex.@lock()
	this.events = GatewayEvents{}
	this.listener_ids = map[string][]u64{}
	this.last_listener = 0
	snapshot := this.events
	gw := this.gateway
	this.events_mutex.unlock()

	sync_listener_events(gw, snapshot)
}

// event_listener_count returns the number of listeners registered for event_name.
pub fn (mut this Client) event_listener_count(event_name string) int {
	target_field := normalize_event_field(event_name)
	if target_field == '' {
		return 0
	}
	this.events_mutex.rlock()
	defer {
		this.events_mutex.runlock()
	}
	return match target_field {
		'on_disconnect' { this.events.on_disconnect.len }
		'on_reconnect' { this.events.on_reconnect.len }
		'on_debug' { this.events.on_debug.len }
		'on_heartbeat_ack' { this.events.on_heartbeat_ack.len }
		'on_ready' { this.events.on_ready.len }
		'on_resumed' { this.events.on_resumed.len }
		'on_rate_limited' { this.events.on_rate_limited.len }
		'on_application_command_permissions_update' {
			this.events.on_application_command_permissions_update.len
		}
		'on_auto_moderation_rule_create' { this.events.on_auto_moderation_rule_create.len }
		'on_auto_moderation_rule_update' { this.events.on_auto_moderation_rule_update.len }
		'on_auto_moderation_rule_delete' { this.events.on_auto_moderation_rule_delete.len }
		'on_auto_moderation_action_execution' {
			this.events.on_auto_moderation_action_execution.len
		}
		'on_channel_create' { this.events.on_channel_create.len }
		'on_channel_update' { this.events.on_channel_update.len }
		'on_channel_delete' { this.events.on_channel_delete.len }
		'on_channel_info' { this.events.on_channel_info.len }
		'on_channel_pins_update' { this.events.on_channel_pins_update.len }
		'on_thread_create' { this.events.on_thread_create.len }
		'on_thread_update' { this.events.on_thread_update.len }
		'on_thread_delete' { this.events.on_thread_delete.len }
		'on_thread_list_sync' { this.events.on_thread_list_sync.len }
		'on_thread_member_update' { this.events.on_thread_member_update.len }
		'on_thread_members_update' { this.events.on_thread_members_update.len }
		'on_entitlement_create' { this.events.on_entitlement_create.len }
		'on_entitlement_update' { this.events.on_entitlement_update.len }
		'on_entitlement_delete' { this.events.on_entitlement_delete.len }
		'on_guild_join' { this.events.on_guild_join.len }
		'on_guild_create' { this.events.on_guild_create.len }
		'on_guild_update' { this.events.on_guild_update.len }
		'on_guild_delete' { this.events.on_guild_delete.len }
		'on_guild_audit_log_entry_create' { this.events.on_guild_audit_log_entry_create.len }
		'on_guild_ban_add' { this.events.on_guild_ban_add.len }
		'on_guild_ban_remove' { this.events.on_guild_ban_remove.len }
		'on_guild_emojis_update' { this.events.on_guild_emojis_update.len }
		'on_guild_stickers_update' { this.events.on_guild_stickers_update.len }
		'on_guild_integrations_update' { this.events.on_guild_integrations_update.len }
		'on_guild_member_add' { this.events.on_guild_member_add.len }
		'on_guild_member_update' { this.events.on_guild_member_update.len }
		'on_guild_member_remove' { this.events.on_guild_member_remove.len }
		'on_guild_members_chunk' { this.events.on_guild_members_chunk.len }
		'on_guild_role_create' { this.events.on_guild_role_create.len }
		'on_guild_role_update' { this.events.on_guild_role_update.len }
		'on_guild_role_delete' { this.events.on_guild_role_delete.len }
		'on_guild_scheduled_event_create' { this.events.on_guild_scheduled_event_create.len }
		'on_guild_scheduled_event_update' { this.events.on_guild_scheduled_event_update.len }
		'on_guild_scheduled_event_delete' { this.events.on_guild_scheduled_event_delete.len }
		'on_guild_scheduled_event_user_add' { this.events.on_guild_scheduled_event_user_add.len }
		'on_guild_scheduled_event_user_remove' {
			this.events.on_guild_scheduled_event_user_remove.len
		}
		'on_guild_soundboard_sound_create' { this.events.on_guild_soundboard_sound_create.len }
		'on_guild_soundboard_sound_update' { this.events.on_guild_soundboard_sound_update.len }
		'on_guild_soundboard_sound_delete' { this.events.on_guild_soundboard_sound_delete.len }
		'on_guild_soundboard_sounds_update' { this.events.on_guild_soundboard_sounds_update.len }
		'on_integration_create' { this.events.on_integration_create.len }
		'on_integration_update' { this.events.on_integration_update.len }
		'on_integration_delete' { this.events.on_integration_delete.len }
		'on_interaction_create' { this.events.on_interaction_create.len }
		'on_invite_create' { this.events.on_invite_create.len }
		'on_invite_delete' { this.events.on_invite_delete.len }
		'on_message_create' { this.events.on_message_create.len }
		'on_message_update' { this.events.on_message_update.len }
		'on_message_delete' { this.events.on_message_delete.len }
		'on_message_delete_bulk' { this.events.on_message_delete_bulk.len }
		'on_message_reaction_add' { this.events.on_message_reaction_add.len }
		'on_message_reaction_remove' { this.events.on_message_reaction_remove.len }
		'on_message_reaction_remove_all' { this.events.on_message_reaction_remove_all.len }
		'on_message_reaction_remove_emoji' { this.events.on_message_reaction_remove_emoji.len }
		'on_message_poll_vote_add' { this.events.on_message_poll_vote_add.len }
		'on_message_poll_vote_remove' { this.events.on_message_poll_vote_remove.len }
		'on_presence_update' { this.events.on_presence_update.len }
		'on_stage_instance_create' { this.events.on_stage_instance_create.len }
		'on_stage_instance_update' { this.events.on_stage_instance_update.len }
		'on_stage_instance_delete' { this.events.on_stage_instance_delete.len }
		'on_subscription_create' { this.events.on_subscription_create.len }
		'on_subscription_update' { this.events.on_subscription_update.len }
		'on_subscription_delete' { this.events.on_subscription_delete.len }
		'on_typing_start' { this.events.on_typing_start.len }
		'on_user_update' { this.events.on_user_update.len }
		'on_voice_channel_effect_send' { this.events.on_voice_channel_effect_send.len }
		'on_voice_state_update' { this.events.on_voice_state_update.len }
		'on_voice_server_update' { this.events.on_voice_server_update.len }
		'on_webhooks_update' { this.events.on_webhooks_update.len }
		'on_error' { this.events.on_error.len }
		'on_raw_dispatch' { this.events.on_raw_dispatch.len }
		else { 0 }
	}
}

// listener_count returns the total number of listeners registered across all gateway events.
pub fn (mut this Client) listener_count() int {
	this.events_mutex.rlock()
	defer {
		this.events_mutex.runlock()
	}
	return this.events.on_disconnect.len +
		this.events.on_reconnect.len +
		this.events.on_debug.len +
		this.events.on_heartbeat_ack.len +
		this.events.on_ready.len +
		this.events.on_resumed.len +
		this.events.on_rate_limited.len +
		this.events.on_application_command_permissions_update.len +
		this.events.on_auto_moderation_rule_create.len +
		this.events.on_auto_moderation_rule_update.len +
		this.events.on_auto_moderation_rule_delete.len +
		this.events.on_auto_moderation_action_execution.len +
		this.events.on_channel_create.len +
		this.events.on_channel_update.len +
		this.events.on_channel_delete.len +
		this.events.on_channel_info.len +
		this.events.on_channel_pins_update.len +
		this.events.on_thread_create.len +
		this.events.on_thread_update.len +
		this.events.on_thread_delete.len +
		this.events.on_thread_list_sync.len +
		this.events.on_thread_member_update.len +
		this.events.on_thread_members_update.len +
		this.events.on_entitlement_create.len +
		this.events.on_entitlement_update.len +
		this.events.on_entitlement_delete.len +
		this.events.on_guild_join.len +
		this.events.on_guild_create.len +
		this.events.on_guild_update.len +
		this.events.on_guild_delete.len +
		this.events.on_guild_audit_log_entry_create.len +
		this.events.on_guild_ban_add.len +
		this.events.on_guild_ban_remove.len +
		this.events.on_guild_emojis_update.len +
		this.events.on_guild_stickers_update.len +
		this.events.on_guild_integrations_update.len +
		this.events.on_guild_member_add.len +
		this.events.on_guild_member_update.len +
		this.events.on_guild_member_remove.len +
		this.events.on_guild_members_chunk.len +
		this.events.on_guild_role_create.len +
		this.events.on_guild_role_update.len +
		this.events.on_guild_role_delete.len +
		this.events.on_guild_scheduled_event_create.len +
		this.events.on_guild_scheduled_event_update.len +
		this.events.on_guild_scheduled_event_delete.len +
		this.events.on_guild_scheduled_event_user_add.len +
		this.events.on_guild_scheduled_event_user_remove.len +
		this.events.on_guild_soundboard_sound_create.len +
		this.events.on_guild_soundboard_sound_update.len +
		this.events.on_guild_soundboard_sound_delete.len +
		this.events.on_guild_soundboard_sounds_update.len +
		this.events.on_integration_create.len +
		this.events.on_integration_update.len +
		this.events.on_integration_delete.len +
		this.events.on_interaction_create.len +
		this.events.on_invite_create.len +
		this.events.on_invite_delete.len +
		this.events.on_message_create.len +
		this.events.on_message_update.len +
		this.events.on_message_delete.len +
		this.events.on_message_delete_bulk.len +
		this.events.on_message_reaction_add.len +
		this.events.on_message_reaction_remove.len +
		this.events.on_message_reaction_remove_all.len +
		this.events.on_message_reaction_remove_emoji.len +
		this.events.on_message_poll_vote_add.len +
		this.events.on_message_poll_vote_remove.len +
		this.events.on_presence_update.len +
		this.events.on_stage_instance_create.len +
		this.events.on_stage_instance_update.len +
		this.events.on_stage_instance_delete.len +
		this.events.on_subscription_create.len +
		this.events.on_subscription_update.len +
		this.events.on_subscription_delete.len +
		this.events.on_typing_start.len +
		this.events.on_user_update.len +
		this.events.on_voice_channel_effect_send.len +
		this.events.on_voice_state_update.len +
		this.events.on_voice_server_update.len +
		this.events.on_webhooks_update.len +
		this.events.on_error.len +
		this.events.on_raw_dispatch.len
}
