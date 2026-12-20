module core

import json2
import net.http

// Webhook represents a Discord webhook configuration.
pub struct Webhook {
pub:
	id             string
	webhook_type   int @[json: 'type']
	guild_id       ?string
	channel_id     ?string
	user           ?User
	name           ?string
	avatar         ?string
	token          ?string
	application_id ?string
	source_guild   ?PartialWebhookGuild
	source_channel ?PartialWebhookChannel
	url            ?string
}

// PartialWebhookGuild summarizes the source guild of a channel-follower webhook.
pub struct PartialWebhookGuild {
pub:
	id   string
	name string
	icon ?string
}

// PartialWebhookChannel summarizes the source channel of a channel-follower webhook.
pub struct PartialWebhookChannel {
pub:
	id   string
	name string
}

// CreateWebhookParams configures a new webhook creation request.
pub struct CreateWebhookParams {
pub mut:
	name   string
	avatar ?string
}

// EditWebhookParams configures updates to an existing webhook.
pub struct EditWebhookParams {
pub mut:
	name       ?string
	avatar     ?string
	channel_id ?string
}

// ExecuteWebhookParams specifies the message payload sent when executing a webhook.
pub struct ExecuteWebhookParams {
pub mut:
	content          ?string
	username         ?string
	avatar_url       ?string
	tts              ?bool
	embeds           ?[]Embed
	allowed_mentions ?AllowedMentions
	components       ?[]MessageComponent
}

// WebhookClient provides REST methods for managing and executing Discord webhooks.
@[heap]
pub struct WebhookClient {
pub:
	endpoint string = '/webhooks'
pub mut:
	bc &Client
}

// new_webhook_client constructs a WebhookClient attached to bc.
pub fn new_webhook_client(bc &Client) &WebhookClient {
	return &WebhookClient{
		bc: bc
	}
}

// fetch retrieves a webhook by ID.
pub fn (this &WebhookClient) fetch(webhook_id string) !Webhook {
	res := this.bc.raw_request(.get, '${this.endpoint}/${webhook_id}', http.FetchConfig{})!
	return decode_response[Webhook](res)
}

// execute posts a message via webhook_id and token, waiting for the created Message response.
pub fn (this &WebhookClient) execute(webhook_id string, token string, params ExecuteWebhookParams) !Message {
	res := this.bc.raw_request(.post, '${this.endpoint}/${webhook_id}/${token}?wait=true', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[Message](res)
}

// delete permanently deletes webhook_id.
pub fn (this &WebhookClient) delete(webhook_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.delete, '${this.endpoint}/${webhook_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

// edit modifies an existing webhook's name, avatar, or target channel.
pub fn (this &WebhookClient) edit(webhook_id string, params EditWebhookParams, reason ?string) !Webhook {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.patch, '${this.endpoint}/${webhook_id}', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	return decode_response[Webhook](res)
}
