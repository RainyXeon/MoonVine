module core

import net.http
import json2

// AutoModerationRule represents a guild Auto Moderation rule returned by Discord.
pub struct AutoModerationRule {
pub:
	id               string
	guild_id         string
	name             string
	creator_id       string
	event_type       int
	trigger_type     int
	trigger_metadata AutoModerationTriggerMetadata
	actions          []AutoModerationAction
	enabled          bool
	exempt_roles     []string
	exempt_channels  []string
}

// AutoModerationTriggerMetadata defines trigger matching criteria for an Auto Moderation rule.
pub struct AutoModerationTriggerMetadata {
pub:
	keyword_filter                  ?[]string
	regex_patterns                  ?[]string
	presets                         ?[]int
	allow_list                      ?[]string
	mention_total_limit             ?int
	mention_raid_protection_enabled ?bool
}

// AutoModerationAction describes an action executed when an Auto Moderation rule triggers.
pub struct AutoModerationAction {
pub:
	action_type int @[json: 'type']
	metadata    ?AutoModerationActionMetadata
}

// AutoModerationActionMetadata holds action-specific settings such as target channel or timeout duration.
pub struct AutoModerationActionMetadata {
pub:
	channel_id       ?string
	duration_seconds ?int
	custom_message   ?string
}

// CreateAutoModerationRuleParams configures creation of a new guild Auto Moderation rule.
pub struct CreateAutoModerationRuleParams {
pub mut:
	name             string
	event_type       int
	trigger_type     int
	trigger_metadata ?AutoModerationTriggerMetadata
	actions          []AutoModerationAction
	enabled          ?bool
	exempt_roles     ?[]string
	exempt_channels  ?[]string
}

// ModifyAutoModerationRuleParams configures updates to an existing guild Auto Moderation rule.
pub struct ModifyAutoModerationRuleParams {
pub mut:
	name             ?string
	event_type       ?int
	trigger_metadata ?AutoModerationTriggerMetadata
	actions          ?[]AutoModerationAction
	enabled          ?bool
	exempt_roles     ?[]string
	exempt_channels  ?[]string
}

// AutoModerationClient provides REST methods for managing guild Auto Moderation rules.
pub struct AutoModerationClient {
pub:
	endpoint string = '/guilds'
pub mut:
	bc &Client
}

// new_auto_moderation_client constructs an AutoModerationClient attached to bc.
pub fn new_auto_moderation_client(bc &Client) &AutoModerationClient {
	return &AutoModerationClient{ bc: bc }
}

// fetch_rules lists all Auto Moderation rules configured for guild_id.
pub fn (this &AutoModerationClient) fetch_rules(guild_id string) ![]AutoModerationRule {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/auto-moderation/rules', http.FetchConfig{})!
	return decode_response_list[AutoModerationRule](res)
}

// fetch_rule retrieves a single Auto Moderation rule by ID.
pub fn (this &AutoModerationClient) fetch_rule(guild_id string, rule_id string) !AutoModerationRule {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/auto-moderation/rules/${rule_id}', http.FetchConfig{})!
	return decode_response[AutoModerationRule](res)
}

// create_rule creates an Auto Moderation rule in guild_id with an optional audit log reason.
pub fn (this &AutoModerationClient) create_rule(guild_id string, rule CreateAutoModerationRuleParams, reason ?string) !AutoModerationRule {
	mut header := http.new_header()
	if r := reason {
		header.add_custom('X-Audit-Log-Reason', r)!
	}

	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/auto-moderation/rules', http.FetchConfig{
		data:   json2.encode(rule)
		header: header
	})!
	return decode_response[AutoModerationRule](res)
}

// edit_rule modifies an existing Auto Moderation rule in guild_id with an optional audit log reason.
pub fn (this &AutoModerationClient) edit_rule(guild_id string, rule_id string, rule ModifyAutoModerationRuleParams, reason ?string) !AutoModerationRule {
	mut header := http.new_header()
	if r := reason {
		header.add_custom('X-Audit-Log-Reason', r)!
	}

	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/auto-moderation/rules/${rule_id}', http.FetchConfig{
		data:   json2.encode(rule)
		header: header
	})!
	return decode_response[AutoModerationRule](res)
}

// delete_rule deletes an Auto Moderation rule from guild_id.
pub fn (this &AutoModerationClient) delete_rule(guild_id string, rule_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/auto-moderation/rules/${rule_id}', http.FetchConfig{})!
	check_response(res)!
}
