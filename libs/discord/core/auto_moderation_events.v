module core

// AutoModerationActionExecutionEvent represents an AUTO_MODERATION_ACTION_EXECUTION gateway event.
pub struct AutoModerationActionExecutionEvent {
pub:
	guild_id                string
	action                  AutoModerationAction
	rule_id                 string
	rule_trigger_type       int
	user_id                 string
	channel_id              ?string
	message_id              ?string
	alert_system_message_id ?string
	content                 string
	matched_keyword         ?string
	matched_content         ?string
}

// AutoModerationRuleCreateEvent wraps an Auto Moderation rule created in a guild.
pub struct AutoModerationRuleCreateEvent {
pub:
	auto_moderation_rule AutoModerationRule
}

// AutoModerationRuleUpdateEvent wraps an Auto Moderation rule updated in a guild.
pub struct AutoModerationRuleUpdateEvent {
pub:
	auto_moderation_rule AutoModerationRule
}

// AutoModerationRuleDeleteEvent wraps an Auto Moderation rule deleted from a guild.
pub struct AutoModerationRuleDeleteEvent {
pub:
	auto_moderation_rule AutoModerationRule
}
