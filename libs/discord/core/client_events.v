module core

// on_ready registers a handler for READY gateway events and returns this for chaining.
pub fn (mut this Client) on_ready(handler fn (ReadyEvent)) &Client {
	this.lock_events()
	this.events.on_ready << handler
	this.finish_record_listener('on_ready')
	return this
}

// on_message_create registers a handler for MESSAGE_CREATE events and returns this for chaining.
pub fn (mut this Client) on_message_create(handler fn (Message)) &Client {
	this.lock_events()
	this.events.on_message_create << handler
	this.finish_record_listener('on_message_create')
	return this
}

// on_interaction_create registers a handler for INTERACTION_CREATE events and returns this for chaining.
pub fn (mut this Client) on_interaction_create(handler fn (InteractionCreateEvent)) &Client {
	this.lock_events()
	this.events.on_interaction_create << handler
	this.finish_record_listener('on_interaction_create')
	return this
}

// on_error registers a handler for gateway errors and returns this for chaining.
pub fn (mut this Client) on_error(handler GatewayErrorHandler) &Client {
	this.lock_events()
	this.events.on_error << handler
	this.finish_record_listener('on_error')
	return this
}

// on_resumed registers a handler for RESUMED gateway events and returns this for chaining.
pub fn (mut this Client) on_resumed(handler fn (ResumedEvent)) &Client {
	this.lock_events()
	this.events.on_resumed << handler
	this.finish_record_listener('on_resumed')
	return this
}

// on_message_update registers a handler for MESSAGE_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_message_update(handler fn (Message)) &Client {
	this.lock_events()
	this.events.on_message_update << handler
	this.finish_record_listener('on_message_update')
	return this
}

// on_message_delete registers a handler for MESSAGE_DELETE events and returns this for chaining.
pub fn (mut this Client) on_message_delete(handler fn (MessageDeleteEvent)) &Client {
	this.lock_events()
	this.events.on_message_delete << handler
	this.finish_record_listener('on_message_delete')
	return this
}

// on_message_delete_bulk registers a handler for MESSAGE_DELETE_BULK events and returns this for chaining.
pub fn (mut this Client) on_message_delete_bulk(handler fn (MessageDeleteBulkEvent)) &Client {
	this.lock_events()
	this.events.on_message_delete_bulk << handler
	this.finish_record_listener('on_message_delete_bulk')
	return this
}

// on_message_reaction_add registers a handler for MESSAGE_REACTION_ADD events and returns this for chaining.
pub fn (mut this Client) on_message_reaction_add(handler fn (MessageReactionEvent)) &Client {
	this.lock_events()
	this.events.on_message_reaction_add << handler
	this.finish_record_listener('on_message_reaction_add')
	return this
}

// on_message_reaction_remove registers a handler for MESSAGE_REACTION_REMOVE events and returns this for chaining.
pub fn (mut this Client) on_message_reaction_remove(handler fn (MessageReactionRemoveEvent)) &Client {
	this.lock_events()
	this.events.on_message_reaction_remove << handler
	this.finish_record_listener('on_message_reaction_remove')
	return this
}

// on_guild_create registers a handler for GUILD_CREATE events and returns this for chaining.
pub fn (mut this Client) on_guild_create(handler fn (Guild)) &Client {
	this.lock_events()
	this.events.on_guild_create << handler
	this.finish_record_listener('on_guild_create')
	return this
}

// on_guild_update registers a handler for GUILD_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_guild_update(handler fn (Guild)) &Client {
	this.lock_events()
	this.events.on_guild_update << handler
	this.finish_record_listener('on_guild_update')
	return this
}

// on_guild_delete registers a handler for GUILD_DELETE events and returns this for chaining.
pub fn (mut this Client) on_guild_delete(handler fn (GuildDeleteEvent)) &Client {
	this.lock_events()
	this.events.on_guild_delete << handler
	this.finish_record_listener('on_guild_delete')
	return this
}

// on_guild_member_add registers a handler for GUILD_MEMBER_ADD events and returns this for chaining.
pub fn (mut this Client) on_guild_member_add(handler fn (GuildMember)) &Client {
	this.lock_events()
	this.events.on_guild_member_add << handler
	this.finish_record_listener('on_guild_member_add')
	return this
}

// on_guild_member_update registers a handler for GUILD_MEMBER_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_guild_member_update(handler fn (GuildMemberUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_guild_member_update << handler
	this.finish_record_listener('on_guild_member_update')
	return this
}

// on_guild_member_remove registers a handler for GUILD_MEMBER_REMOVE events and returns this for chaining.
pub fn (mut this Client) on_guild_member_remove(handler fn (GuildMemberRemoveEvent)) &Client {
	this.lock_events()
	this.events.on_guild_member_remove << handler
	this.finish_record_listener('on_guild_member_remove')
	return this
}

// on_voice_state_update registers a handler for VOICE_STATE_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_voice_state_update(handler fn (VoiceStateEvent)) &Client {
	this.lock_events()
	this.events.on_voice_state_update << handler
	this.finish_record_listener('on_voice_state_update')
	return this
}

// on_voice_server_update registers a handler for VOICE_SERVER_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_voice_server_update(handler fn (VoiceServerEvent)) &Client {
	this.lock_events()
	this.events.on_voice_server_update << handler
	this.finish_record_listener('on_voice_server_update')
	return this
}

// on_presence_update registers a handler for PRESENCE_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_presence_update(handler fn (PresenceUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_presence_update << handler
	this.finish_record_listener('on_presence_update')
	return this
}

// on_typing_start registers a handler for TYPING_START events and returns this for chaining.
pub fn (mut this Client) on_typing_start(handler fn (TypingStartEvent)) &Client {
	this.lock_events()
	this.events.on_typing_start << handler
	this.finish_record_listener('on_typing_start')
	return this
}

// on_raw_dispatch registers a handler for raw gateway dispatch payloads and returns this for chaining.
pub fn (mut this Client) on_raw_dispatch(handler GatewayDispatchHandler) &Client {
	this.lock_events()
	this.events.on_raw_dispatch << handler
	this.finish_record_listener('on_raw_dispatch')
	return this
}

// on_rate_limited registers a handler for gateway RATE_LIMITED events and returns this for chaining.
pub fn (mut this Client) on_rate_limited(handler fn (RateLimitedEvent)) &Client {
	this.lock_events()
	this.events.on_rate_limited << handler
	this.finish_record_listener('on_rate_limited')
	return this
}

// on_application_command_permissions_update registers a handler for APPLICATION_COMMAND_PERMISSIONS_UPDATE events.
pub fn (mut this Client) on_application_command_permissions_update(handler fn (ApplicationCommandPermissionsUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_application_command_permissions_update << handler
	this.finish_record_listener('on_application_command_permissions_update')
	return this
}

// on_auto_moderation_rule_create registers a handler for AUTO_MODERATION_RULE_CREATE events.
pub fn (mut this Client) on_auto_moderation_rule_create(handler fn (AutoModerationRule)) &Client {
	this.lock_events()
	this.events.on_auto_moderation_rule_create << handler
	this.finish_record_listener('on_auto_moderation_rule_create')
	return this
}

// on_auto_moderation_rule_update registers a handler for AUTO_MODERATION_RULE_UPDATE events.
pub fn (mut this Client) on_auto_moderation_rule_update(handler fn (AutoModerationRule)) &Client {
	this.lock_events()
	this.events.on_auto_moderation_rule_update << handler
	this.finish_record_listener('on_auto_moderation_rule_update')
	return this
}

// on_auto_moderation_rule_delete registers a handler for AUTO_MODERATION_RULE_DELETE events.
pub fn (mut this Client) on_auto_moderation_rule_delete(handler fn (AutoModerationRule)) &Client {
	this.lock_events()
	this.events.on_auto_moderation_rule_delete << handler
	this.finish_record_listener('on_auto_moderation_rule_delete')
	return this
}

// on_auto_moderation_action_execution registers a handler for AUTO_MODERATION_ACTION_EXECUTION events.
pub fn (mut this Client) on_auto_moderation_action_execution(handler fn (AutoModerationActionExecutionEvent)) &Client {
	this.lock_events()
	this.events.on_auto_moderation_action_execution << handler
	this.finish_record_listener('on_auto_moderation_action_execution')
	return this
}

// on_channel_create registers a handler for CHANNEL_CREATE events and returns this for chaining.
pub fn (mut this Client) on_channel_create(handler fn (Channel)) &Client {
	this.lock_events()
	this.events.on_channel_create << handler
	this.finish_record_listener('on_channel_create')
	return this
}

// on_channel_update registers a handler for CHANNEL_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_channel_update(handler fn (Channel)) &Client {
	this.lock_events()
	this.events.on_channel_update << handler
	this.finish_record_listener('on_channel_update')
	return this
}

// on_channel_delete registers a handler for CHANNEL_DELETE events and returns this for chaining.
pub fn (mut this Client) on_channel_delete(handler fn (Channel)) &Client {
	this.lock_events()
	this.events.on_channel_delete << handler
	this.finish_record_listener('on_channel_delete')
	return this
}

// on_channel_info registers a handler for channel info events and returns this for chaining.
pub fn (mut this Client) on_channel_info(handler fn (ChannelInfoEvent)) &Client {
	this.lock_events()
	this.events.on_channel_info << handler
	this.finish_record_listener('on_channel_info')
	return this
}

// on_channel_pins_update registers a handler for CHANNEL_PINS_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_channel_pins_update(handler fn (ChannelPinsUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_channel_pins_update << handler
	this.finish_record_listener('on_channel_pins_update')
	return this
}

// on_thread_create registers a handler for THREAD_CREATE events and returns this for chaining.
pub fn (mut this Client) on_thread_create(handler fn (Channel)) &Client {
	this.lock_events()
	this.events.on_thread_create << handler
	this.finish_record_listener('on_thread_create')
	return this
}

// on_thread_update registers a handler for THREAD_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_thread_update(handler fn (Channel)) &Client {
	this.lock_events()
	this.events.on_thread_update << handler
	this.finish_record_listener('on_thread_update')
	return this
}

// on_thread_delete registers a handler for THREAD_DELETE events and returns this for chaining.
pub fn (mut this Client) on_thread_delete(handler fn (ThreadDeleteEvent)) &Client {
	this.lock_events()
	this.events.on_thread_delete << handler
	this.finish_record_listener('on_thread_delete')
	return this
}

// on_thread_list_sync registers a handler for THREAD_LIST_SYNC events and returns this for chaining.
pub fn (mut this Client) on_thread_list_sync(handler fn (ThreadListSyncEvent)) &Client {
	this.lock_events()
	this.events.on_thread_list_sync << handler
	this.finish_record_listener('on_thread_list_sync')
	return this
}

// on_thread_member_update registers a handler for THREAD_MEMBER_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_thread_member_update(handler fn (ThreadMemberUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_thread_member_update << handler
	this.finish_record_listener('on_thread_member_update')
	return this
}

// on_thread_members_update registers a handler for THREAD_MEMBERS_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_thread_members_update(handler fn (ThreadMembersUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_thread_members_update << handler
	this.finish_record_listener('on_thread_members_update')
	return this
}

// on_entitlement_create registers a handler for ENTITLEMENT_CREATE events and returns this for chaining.
pub fn (mut this Client) on_entitlement_create(handler fn (Entitlement)) &Client {
	this.lock_events()
	this.events.on_entitlement_create << handler
	this.finish_record_listener('on_entitlement_create')
	return this
}

// on_entitlement_update registers a handler for ENTITLEMENT_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_entitlement_update(handler fn (Entitlement)) &Client {
	this.lock_events()
	this.events.on_entitlement_update << handler
	this.finish_record_listener('on_entitlement_update')
	return this
}

// on_entitlement_delete registers a handler for ENTITLEMENT_DELETE events and returns this for chaining.
pub fn (mut this Client) on_entitlement_delete(handler fn (Entitlement)) &Client {
	this.lock_events()
	this.events.on_entitlement_delete << handler
	this.finish_record_listener('on_entitlement_delete')
	return this
}

// on_guild_audit_log_entry_create registers a handler for GUILD_AUDIT_LOG_ENTRY_CREATE events.
pub fn (mut this Client) on_guild_audit_log_entry_create(handler fn (GuildAuditLogEntryCreateEvent)) &Client {
	this.lock_events()
	this.events.on_guild_audit_log_entry_create << handler
	this.finish_record_listener('on_guild_audit_log_entry_create')
	return this
}

// on_guild_ban_add registers a handler for GUILD_BAN_ADD events and returns this for chaining.
pub fn (mut this Client) on_guild_ban_add(handler fn (GuildBanEvent)) &Client {
	this.lock_events()
	this.events.on_guild_ban_add << handler
	this.finish_record_listener('on_guild_ban_add')
	return this
}

// on_guild_ban_remove registers a handler for GUILD_BAN_REMOVE events and returns this for chaining.
pub fn (mut this Client) on_guild_ban_remove(handler fn (GuildBanEvent)) &Client {
	this.lock_events()
	this.events.on_guild_ban_remove << handler
	this.finish_record_listener('on_guild_ban_remove')
	return this
}

// on_guild_emojis_update registers a handler for GUILD_EMOJIS_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_guild_emojis_update(handler fn (GuildEmojisUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_guild_emojis_update << handler
	this.finish_record_listener('on_guild_emojis_update')
	return this
}

// on_guild_stickers_update registers a handler for GUILD_STICKERS_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_guild_stickers_update(handler fn (GuildStickersUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_guild_stickers_update << handler
	this.finish_record_listener('on_guild_stickers_update')
	return this
}

// on_guild_integrations_update registers a handler for GUILD_INTEGRATIONS_UPDATE events.
pub fn (mut this Client) on_guild_integrations_update(handler fn (GuildIntegrationsUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_guild_integrations_update << handler
	this.finish_record_listener('on_guild_integrations_update')
	return this
}

// on_guild_members_chunk registers a handler for GUILD_MEMBERS_CHUNK events and returns this for chaining.
pub fn (mut this Client) on_guild_members_chunk(handler fn (GuildMembersChunkEvent)) &Client {
	this.lock_events()
	this.events.on_guild_members_chunk << handler
	this.finish_record_listener('on_guild_members_chunk')
	return this
}

// on_guild_role_create registers a handler for GUILD_ROLE_CREATE events and returns this for chaining.
pub fn (mut this Client) on_guild_role_create(handler fn (GuildRoleEvent)) &Client {
	this.lock_events()
	this.events.on_guild_role_create << handler
	this.finish_record_listener('on_guild_role_create')
	return this
}

// on_guild_role_update registers a handler for GUILD_ROLE_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_guild_role_update(handler fn (GuildRoleEvent)) &Client {
	this.lock_events()
	this.events.on_guild_role_update << handler
	this.finish_record_listener('on_guild_role_update')
	return this
}

// on_guild_role_delete registers a handler for GUILD_ROLE_DELETE events and returns this for chaining.
pub fn (mut this Client) on_guild_role_delete(handler fn (GuildRoleDeleteEvent)) &Client {
	this.lock_events()
	this.events.on_guild_role_delete << handler
	this.finish_record_listener('on_guild_role_delete')
	return this
}

// on_guild_scheduled_event_create registers a handler for GUILD_SCHEDULED_EVENT_CREATE events.
pub fn (mut this Client) on_guild_scheduled_event_create(handler fn (GuildScheduledEvent)) &Client {
	this.lock_events()
	this.events.on_guild_scheduled_event_create << handler
	this.finish_record_listener('on_guild_scheduled_event_create')
	return this
}

// on_guild_scheduled_event_update registers a handler for GUILD_SCHEDULED_EVENT_UPDATE events.
pub fn (mut this Client) on_guild_scheduled_event_update(handler fn (GuildScheduledEvent)) &Client {
	this.lock_events()
	this.events.on_guild_scheduled_event_update << handler
	this.finish_record_listener('on_guild_scheduled_event_update')
	return this
}

// on_guild_scheduled_event_delete registers a handler for GUILD_SCHEDULED_EVENT_DELETE events.
pub fn (mut this Client) on_guild_scheduled_event_delete(handler fn (GuildScheduledEvent)) &Client {
	this.lock_events()
	this.events.on_guild_scheduled_event_delete << handler
	this.finish_record_listener('on_guild_scheduled_event_delete')
	return this
}

// on_guild_scheduled_event_user_add registers a handler for GUILD_SCHEDULED_EVENT_USER_ADD events.
pub fn (mut this Client) on_guild_scheduled_event_user_add(handler fn (GuildScheduledEventUserAddEvent)) &Client {
	this.lock_events()
	this.events.on_guild_scheduled_event_user_add << handler
	this.finish_record_listener('on_guild_scheduled_event_user_add')
	return this
}

// on_guild_scheduled_event_user_remove registers a handler for GUILD_SCHEDULED_EVENT_USER_REMOVE events.
pub fn (mut this Client) on_guild_scheduled_event_user_remove(handler fn (GuildScheduledEventUserRemoveEvent)) &Client {
	this.lock_events()
	this.events.on_guild_scheduled_event_user_remove << handler
	this.finish_record_listener('on_guild_scheduled_event_user_remove')
	return this
}

// on_guild_soundboard_sound_create registers a handler for GUILD_SOUNDBOARD_SOUND_CREATE events.
pub fn (mut this Client) on_guild_soundboard_sound_create(handler fn (SoundboardSound)) &Client {
	this.lock_events()
	this.events.on_guild_soundboard_sound_create << handler
	this.finish_record_listener('on_guild_soundboard_sound_create')
	return this
}

// on_guild_soundboard_sound_update registers a handler for GUILD_SOUNDBOARD_SOUND_UPDATE events.
pub fn (mut this Client) on_guild_soundboard_sound_update(handler fn (SoundboardSound)) &Client {
	this.lock_events()
	this.events.on_guild_soundboard_sound_update << handler
	this.finish_record_listener('on_guild_soundboard_sound_update')
	return this
}

// on_guild_soundboard_sound_delete registers a handler for GUILD_SOUNDBOARD_SOUND_DELETE events.
pub fn (mut this Client) on_guild_soundboard_sound_delete(handler fn (GuildSoundboardSoundDeleteEvent)) &Client {
	this.lock_events()
	this.events.on_guild_soundboard_sound_delete << handler
	this.finish_record_listener('on_guild_soundboard_sound_delete')
	return this
}

// on_guild_soundboard_sounds_update registers a handler for GUILD_SOUNDBOARD_SOUNDS_UPDATE events.
pub fn (mut this Client) on_guild_soundboard_sounds_update(handler fn (SoundboardSoundsUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_guild_soundboard_sounds_update << handler
	this.finish_record_listener('on_guild_soundboard_sounds_update')
	return this
}

// on_integration_create registers a handler for INTEGRATION_CREATE events and returns this for chaining.
pub fn (mut this Client) on_integration_create(handler fn (IntegrationCreateUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_integration_create << handler
	this.finish_record_listener('on_integration_create')
	return this
}

// on_integration_update registers a handler for INTEGRATION_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_integration_update(handler fn (IntegrationCreateUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_integration_update << handler
	this.finish_record_listener('on_integration_update')
	return this
}

// on_integration_delete registers a handler for INTEGRATION_DELETE events and returns this for chaining.
pub fn (mut this Client) on_integration_delete(handler fn (IntegrationEvent)) &Client {
	this.lock_events()
	this.events.on_integration_delete << handler
	this.finish_record_listener('on_integration_delete')
	return this
}

// on_invite_create registers a handler for INVITE_CREATE events and returns this for chaining.
pub fn (mut this Client) on_invite_create(handler fn (InviteCreateEvent)) &Client {
	this.lock_events()
	this.events.on_invite_create << handler
	this.finish_record_listener('on_invite_create')
	return this
}

// on_invite_delete registers a handler for INVITE_DELETE events and returns this for chaining.
pub fn (mut this Client) on_invite_delete(handler fn (InviteDeleteEvent)) &Client {
	this.lock_events()
	this.events.on_invite_delete << handler
	this.finish_record_listener('on_invite_delete')
	return this
}

// on_message_reaction_remove_all registers a handler for MESSAGE_REACTION_REMOVE_ALL events.
pub fn (mut this Client) on_message_reaction_remove_all(handler fn (MessageReactionRemoveAllEvent)) &Client {
	this.lock_events()
	this.events.on_message_reaction_remove_all << handler
	this.finish_record_listener('on_message_reaction_remove_all')
	return this
}

// on_message_reaction_remove_emoji registers a handler for MESSAGE_REACTION_REMOVE_EMOJI events.
pub fn (mut this Client) on_message_reaction_remove_emoji(handler fn (MessageReactionRemoveEmojiEvent)) &Client {
	this.lock_events()
	this.events.on_message_reaction_remove_emoji << handler
	this.finish_record_listener('on_message_reaction_remove_emoji')
	return this
}

// on_message_poll_vote_add registers a handler for MESSAGE_POLL_VOTE_ADD events and returns this for chaining.
pub fn (mut this Client) on_message_poll_vote_add(handler fn (MessagePollVoteEvent)) &Client {
	this.lock_events()
	this.events.on_message_poll_vote_add << handler
	this.finish_record_listener('on_message_poll_vote_add')
	return this
}

// on_message_poll_vote_remove registers a handler for MESSAGE_POLL_VOTE_REMOVE events.
pub fn (mut this Client) on_message_poll_vote_remove(handler fn (MessagePollVoteRemoveEvent)) &Client {
	this.lock_events()
	this.events.on_message_poll_vote_remove << handler
	this.finish_record_listener('on_message_poll_vote_remove')
	return this
}

// on_stage_instance_create registers a handler for STAGE_INSTANCE_CREATE events.
pub fn (mut this Client) on_stage_instance_create(handler fn (StageInstance)) &Client {
	this.lock_events()
	this.events.on_stage_instance_create << handler
	this.finish_record_listener('on_stage_instance_create')
	return this
}

// on_stage_instance_update registers a handler for STAGE_INSTANCE_UPDATE events.
pub fn (mut this Client) on_stage_instance_update(handler fn (StageInstance)) &Client {
	this.lock_events()
	this.events.on_stage_instance_update << handler
	this.finish_record_listener('on_stage_instance_update')
	return this
}

// on_stage_instance_delete registers a handler for STAGE_INSTANCE_DELETE events.
pub fn (mut this Client) on_stage_instance_delete(handler fn (StageInstance)) &Client {
	this.lock_events()
	this.events.on_stage_instance_delete << handler
	this.finish_record_listener('on_stage_instance_delete')
	return this
}

// on_subscription_create registers a handler for SUBSCRIPTION_CREATE events and returns this for chaining.
pub fn (mut this Client) on_subscription_create(handler fn (SubscriptionEvent)) &Client {
	this.lock_events()
	this.events.on_subscription_create << handler
	this.finish_record_listener('on_subscription_create')
	return this
}

// on_subscription_update registers a handler for SUBSCRIPTION_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_subscription_update(handler fn (SubscriptionEvent)) &Client {
	this.lock_events()
	this.events.on_subscription_update << handler
	this.finish_record_listener('on_subscription_update')
	return this
}

// on_subscription_delete registers a handler for SUBSCRIPTION_DELETE events and returns this for chaining.
pub fn (mut this Client) on_subscription_delete(handler fn (SubscriptionEvent)) &Client {
	this.lock_events()
	this.events.on_subscription_delete << handler
	this.finish_record_listener('on_subscription_delete')
	return this
}

// on_user_update registers a handler for USER_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_user_update(handler fn (User)) &Client {
	this.lock_events()
	this.events.on_user_update << handler
	this.finish_record_listener('on_user_update')
	return this
}

// on_voice_channel_effect_send registers a handler for VOICE_CHANNEL_EFFECT_SEND events.
pub fn (mut this Client) on_voice_channel_effect_send(handler fn (VoiceChannelEffectSendEvent)) &Client {
	this.lock_events()
	this.events.on_voice_channel_effect_send << handler
	this.finish_record_listener('on_voice_channel_effect_send')
	return this
}

// on_webhooks_update registers a handler for WEBHOOKS_UPDATE events and returns this for chaining.
pub fn (mut this Client) on_webhooks_update(handler fn (WebhooksUpdateEvent)) &Client {
	this.lock_events()
	this.events.on_webhooks_update << handler
	this.finish_record_listener('on_webhooks_update')
	return this
}

// on_heartbeat_ack registers a handler invoked with measured heartbeat latency in milliseconds.
pub fn (mut this Client) on_heartbeat_ack(handler fn (i64)) &Client {
	this.lock_events()
	this.events.on_heartbeat_ack << handler
	this.finish_record_listener('on_heartbeat_ack')
	return this
}

// on_disconnect registers a handler for gateway disconnect events and returns this for chaining.
pub fn (mut this Client) on_disconnect(handler fn (GatewayDisconnectEvent)) &Client {
	this.lock_events()
	this.events.on_disconnect << handler
	this.finish_record_listener('on_disconnect')
	return this
}

// on_reconnect registers a handler for gateway reconnect events and returns this for chaining.
pub fn (mut this Client) on_reconnect(handler fn (GatewayReconnectEvent)) &Client {
	this.lock_events()
	this.events.on_reconnect << handler
	this.finish_record_listener('on_reconnect')
	return this
}

// on_debug registers a handler for gateway debug events on the client and active listener.
pub fn (mut this Client) on_debug(handler fn (GatewayDebugEvent)) &Client {
	this.lock_events()
	this.events.on_debug << handler
	this.finish_record_listener('on_debug')
	return this
}

// on_guild_join registers a handler for newly joined guilds (excluding initial READY sync and outages).
pub fn (mut this Client) on_guild_join(handler fn (Guild)) &Client {
	this.lock_events()
	this.events.on_guild_join << handler
	this.finish_record_listener('on_guild_join')
	return this
}
