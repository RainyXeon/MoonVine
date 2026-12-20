module core

// GuildRoleDeletePayload wraps the guild and role IDs for a role deletion event.
pub struct GuildRoleDeletePayload {
pub:
	guild_id string
	role_id  string
}

// ChannelPinsUpdatePayload represents a channel pins update payload.
pub struct ChannelPinsUpdatePayload {
pub:
	guild_id           ?string
	channel_id         string
	last_pin_timestamp ?string
}

// ChannelUpdatePayload wraps the updated channel object.
pub struct ChannelUpdatePayload {
pub:
	channel Channel
}

// ChannelDeletePayload wraps the deleted channel object.
pub struct ChannelDeletePayload {
pub:
	channel Channel
}

// MessageCreatePayload wraps a newly created message object.
pub struct MessageCreatePayload {
pub:
	message Message
}

// MessageUpdatePayload wraps an updated message object.
pub struct MessageUpdatePayload {
pub:
	message Message
}

// ApplicationCommandPermissionsUpdatePayload wraps an application command permissions update event.
pub struct ApplicationCommandPermissionsUpdatePayload {
pub:
	application_command_permissions_update ApplicationCommandPermissionsUpdateEvent
}

// AutoModerationActionExecutionPayload wraps an Auto Moderation action execution event.
pub struct AutoModerationActionExecutionPayload {
pub:
	auto_moderation_action_execution AutoModerationActionExecutionEvent
}

// VoiceStateUpdatePayload wraps a voice state update event.
pub struct VoiceStateUpdatePayload {
pub:
	voice_state VoiceStateEvent
}

// VoiceServerUpdatePayload wraps a voice server update event.
pub struct VoiceServerUpdatePayload {
pub:
	voice_server VoiceServerEvent
}

// PresenceUpdatePayload wraps a presence update event.
pub struct PresenceUpdatePayload {
pub:
	presence PresenceUpdateEvent
}

// TypingStartPayload wraps a typing start event.
pub struct TypingStartPayload {
pub:
	typing_start TypingStartEvent
}

// InteractionCreatePayload wraps an interaction create event.
pub struct InteractionCreatePayload {
pub:
	interaction InteractionCreateEvent
}

// InviteCreatePayload wraps an invite create event.
pub struct InviteCreatePayload {
pub:
	invite InviteCreateEvent
}

// InviteDeletePayload wraps an invite delete event.
pub struct InviteDeletePayload {
pub:
	invite InviteDeleteEvent
}

// IntegrationCreatePayload wraps an integration create event.
pub struct IntegrationCreatePayload {
pub:
	integration IntegrationEvent
}

// IntegrationUpdatePayload wraps an integration update event.
pub struct IntegrationUpdatePayload {
pub:
	integration IntegrationEvent
}

// IntegrationDeletePayload wraps an integration delete event.
pub struct IntegrationDeletePayload {
pub:
	integration IntegrationEvent
}

// WebhooksUpdatePayload wraps a webhooks update event.
pub struct WebhooksUpdatePayload {
pub:
	webhooks_update WebhooksUpdateEvent
}

// StageInstanceCreatePayload wraps a stage instance create event.
pub struct StageInstanceCreatePayload {
pub:
	stage_instance StageInstanceEvent
}

// StageInstanceUpdatePayload wraps a stage instance update event.
pub struct StageInstanceUpdatePayload {
pub:
	stage_instance StageInstanceEvent
}

// StageInstanceDeletePayload wraps a stage instance delete event.
pub struct StageInstanceDeletePayload {
pub:
	stage_instance StageInstanceEvent
}

// VoiceChannelEffectSendPayload wraps a voice channel effect send event.
pub struct VoiceChannelEffectSendPayload {
pub:
	voice_channel_effect_send VoiceChannelEffectSendEvent
}
