module core

import libs.lru_cache
import net.http
import net.urllib
import x.json2

// ChannelClient manages the channel cache and REST operations for channels, messages, reactions, polls, and stickers.
@[heap]
pub struct ChannelClient {
pub:
	endpoint string = '/channels'
pub mut:
	bc    &Client
	cache lru_cache.Cache[string, Channel] = lru_cache.Cache[string, Channel]{ max_entries: lru_cache.unlimited_cache_entries }
}

// new_channel_client constructs a ChannelClient attached to bc.
pub fn new_channel_client(bc &Client) &ChannelClient {
	return &ChannelClient{
		bc: bc
	}
}

// delete_by_guild evicts all cached channels belonging to guild_id.
pub fn (mut c ChannelClient) delete_by_guild(guild_id string) {
	c.cache.mutex.@lock()
	defer {
		c.cache.mutex.unlock()
	}
	mut to_delete := []string{}
	for id, ch in c.cache.data {
		if (ch.guild_id or { '' }) == guild_id {
			to_delete << id
		}
	}
	for id in to_delete {
		c.cache.data.delete(id)
	}
}

// get returns a cached channel bound to the client, if present.
pub fn (mut this ChannelClient) get(channel_id string) ?Channel {
	if mut ch := this.cache.get(channel_id) {
		ch.client = this.bc
		return ch
	}
	return none
}

// fetch returns a cached channel if available, otherwise fetches it from Discord.
pub fn (mut this ChannelClient) fetch(channel_id string) !Channel {
	if mut cached := this.cache.get(channel_id) {
		cached.client = this.bc
		return cached
	}
	return this.fetch_force(channel_id)
}

// fetch_force fetches a channel from Discord and updates the cache.
pub fn (mut this ChannelClient) fetch_force(channel_id string) !Channel {
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}', http.FetchConfig{})!
	mut ch := decode_response[Channel](res)!
	ch.client = this.bc
	this.cache.set(ch.id, ch)
	return ch
}

// edit modifies a channel's settings and updates the cache.
pub fn (mut this ChannelClient) edit(channel_id string, params ChannelEditParams, reason ?string) !Channel {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.patch, '${this.endpoint}/${channel_id}', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	mut ch := decode_response[Channel](res)!
	ch.client = this.bc
	this.cache.set(ch.id, ch)
	return ch
}

// delete deletes or closes a channel and removes it from the cache.
pub fn (mut this ChannelClient) delete(channel_id string, reason ?string) !Channel {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}', http.FetchConfig{
		header: header
	})!
	mut ch := decode_response[Channel](res)!
	ch.client = this.bc
	this.cache.delete(ch.id)
	return ch
}

// edit_overwrite sets permission overwrites for a role or member on channel_id.
pub fn (this &ChannelClient) edit_overwrite(channel_id string, target_id string, overwrite EditChannelPermissionsParams, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.put, '${this.endpoint}/${channel_id}/permissions/${target_id}', http.FetchConfig{
		header: header
		data:   json2.encode(overwrite)
	})!
	check_response(res)!
}

// delete_overwrite removes permission overwrites for a role or member on channel_id.
pub fn (this &ChannelClient) delete_overwrite(channel_id string, target_id string, reason ?string) ! {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/permissions/${target_id}', http.FetchConfig{
		header: header
	})!
	check_response(res)!
}

// create_invite creates an invite for channel_id.
pub fn (this &ChannelClient) create_invite(channel_id string, params CreateInviteParams, reason ?string) !Invite {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/invites', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	return decode_response[Invite](res)
}

// create_webhook creates a webhook on channel_id.
pub fn (this &ChannelClient) create_webhook(channel_id string, params CreateWebhookParams, reason ?string) !Webhook {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/webhooks', http.FetchConfig{
		header: header
		data:   json2.encode(params)
	})!
	return decode_response[Webhook](res)
}

// fetch_message retrieves a single message from channel_id.
pub fn (this &ChannelClient) fetch_message(channel_id string, message_id string) !Message {
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}/messages/${message_id}', http.FetchConfig{})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// fetch_messages lists messages in channel_id matching params.
pub fn (this &ChannelClient) fetch_messages(channel_id string, params MessageQueryParams) ![]Message {
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}/messages${params.query()}', http.FetchConfig{})!
	mut msgs := decode_response_list[Message](res)!
	return this.bind_messages(mut msgs)
}

// send_message posts a message to channel_id.
pub fn (this &ChannelClient) send_message(channel_id string, params CreateMessageParams) !Message {
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/messages', http.FetchConfig{
		data: json2.encode(params)
	})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// edit_message edits an existing message in channel_id.
pub fn (this &ChannelClient) edit_message(channel_id string, message_id string, params EditMessageParams) !Message {
	res := this.bc.raw_request(.patch, '${this.endpoint}/${channel_id}/messages/${message_id}', http.FetchConfig{
		data: json2.encode(params)
	})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// delete_message deletes a message from channel_id.
pub fn (this &ChannelClient) delete_message(channel_id string, message_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/messages/${message_id}', http.FetchConfig{})!
	check_response(res)!
}

// delete_messages_bulk deletes between 2 and 100 messages in a single bulk request.
pub fn (this &ChannelClient) delete_messages_bulk(channel_id string, message_ids []string) ! {
	if message_ids.len < 2 || message_ids.len > 100 {
		return error('bulk delete requires between 2 and 100 message IDs')
	}
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/messages/bulk-delete', http.FetchConfig{
		data: json2.encode({
			'messages': message_ids
		})
	})!
	check_response(res)!
}

// crosspost_message publishes an announcement channel message to following channels.
pub fn (this &ChannelClient) crosspost_message(channel_id string, message_id string) !Message {
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/messages/${message_id}/crosspost', http.FetchConfig{})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// trigger_typing sends a typing indicator to channel_id.
pub fn (this &ChannelClient) trigger_typing(channel_id string) ! {
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/typing', http.FetchConfig{})!
	check_response(res)!
}

// fetch_pins retrieves all pinned messages in channel_id.
pub fn (this &ChannelClient) fetch_pins(channel_id string) ![]Message {
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}/pins', http.FetchConfig{})!
	mut msgs := decode_response_list[Message](res)!
	return this.bind_messages(mut msgs)
}

// fetch_pinned_messages retrieves pinned messages with optional pagination filters.
pub fn (this &ChannelClient) fetch_pinned_messages(channel_id string, before ?string, limit ?int) ![]Message {
	mut pairs := []string{}
	if value := before {
		pairs << 'before=${urllib.query_escape(value)}'
	}
	if value := limit {
		pairs << 'limit=${value}'
	}
	query := build_query(pairs)
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}/pins${query}', http.FetchConfig{})!
	mut msgs := decode_response_list[Message](res)!
	return this.bind_messages(mut msgs)
}

// pin_message pins message_id in channel_id.
pub fn (this &ChannelClient) pin_message(channel_id string, message_id string) ! {
	res := this.bc.raw_request(.put, '${this.endpoint}/${channel_id}/pins/${message_id}', http.FetchConfig{})!
	check_response(res)!
}

// unpin_message unpins message_id in channel_id.
pub fn (this &ChannelClient) unpin_message(channel_id string, message_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/pins/${message_id}', http.FetchConfig{})!
	check_response(res)!
}

// create_reaction adds the current user's emoji reaction to message_id.
pub fn (this &ChannelClient) create_reaction(channel_id string, message_id string, emoji string) ! {
	encoded_emoji := urllib.path_escape(emoji)
	res := this.bc.raw_request(.put, '${this.endpoint}/${channel_id}/messages/${message_id}/reactions/${encoded_emoji}/@me', http.FetchConfig{})!
	check_response(res)!
}

// delete_own_reaction removes the current user's emoji reaction from message_id.
pub fn (this &ChannelClient) delete_own_reaction(channel_id string, message_id string, emoji string) ! {
	encoded_emoji := urllib.path_escape(emoji)
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/messages/${message_id}/reactions/${encoded_emoji}/@me', http.FetchConfig{})!
	check_response(res)!
}

// delete_all_reactions removes all reactions from message_id.
pub fn (this &ChannelClient) delete_all_reactions(channel_id string, message_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/messages/${message_id}/reactions', http.FetchConfig{})!
	check_response(res)!
}

// delete_emoji_reactions removes all reactions for a specific emoji from message_id.
pub fn (this &ChannelClient) delete_emoji_reactions(channel_id string, message_id string, emoji string) ! {
	encoded_emoji := urllib.path_escape(emoji)
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/messages/${message_id}/reactions/${encoded_emoji}', http.FetchConfig{})!
	check_response(res)!
}

// fetch_reaction_users lists users who reacted with emoji on message_id and caches them.
pub fn (this &ChannelClient) fetch_reaction_users(channel_id string, message_id string, emoji string, params MessageReactionQueryParams) ![]User {
	mut pairs := []string{}
	if value := params.reaction_type {
		pairs << 'type=${value}'
	}
	if value := params.after {
		pairs << 'after=${urllib.query_escape(value)}'
	}
	if value := params.limit {
		pairs << 'limit=${value}'
	}
	query := build_query(pairs)
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}/messages/${message_id}/reactions/${urllib.path_escape(emoji)}${query}', http.FetchConfig{})!
	users := decode_response_list[User](res)!
	for user in users {
		this.bc.users.upsert(user)
	}
	return users
}

// expire_poll immediately closes an active poll on message_id.
pub fn (this &ChannelClient) expire_poll(channel_id string, message_id string) !Message {
	res := this.bc.raw_request(.post, '${this.endpoint}/${channel_id}/polls/${message_id}/expire', http.FetchConfig{})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// fetch_poll_answer_voters lists users who voted for answer_id on a poll and caches them.
pub fn (this &ChannelClient) fetch_poll_answer_voters(channel_id string, message_id string, answer_id int, after ?string, limit ?int) !PollAnswerVotersResult {
	mut pairs := []string{}
	if value := after {
		pairs << 'after=${urllib.query_escape(value)}'
	}
	if value := limit {
		pairs << 'limit=${value}'
	}
	query := build_query(pairs)
	res := this.bc.raw_request(.get, '${this.endpoint}/${channel_id}/polls/${message_id}/answers/${answer_id}${query}', http.FetchConfig{})!
	result := decode_response[PollAnswerVotersResult](res)!
	for user in result.users {
		this.bc.users.upsert(user)
	}
	return result
}

// create_poll_vote submits a vote for answer_id on a poll.
pub fn (this &ChannelClient) create_poll_vote(channel_id string, message_id string, answer_id int) ! {
	res := this.bc.raw_request(.put, '${this.endpoint}/${channel_id}/polls/${message_id}/answers/${answer_id}', http.FetchConfig{})!
	check_response(res)!
}

// delete_poll_vote removes the current user's vote for answer_id on a poll.
pub fn (this &ChannelClient) delete_poll_vote(channel_id string, message_id string, answer_id int) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${channel_id}/polls/${message_id}/answers/${answer_id}', http.FetchConfig{})!
	check_response(res)!
}

// fetch_sticker retrieves a sticker by ID.
pub fn (this &ChannelClient) fetch_sticker(sticker_id string) !Sticker {
	res := this.bc.raw_request(.get, '/stickers/${sticker_id}', http.FetchConfig{})!
	return decode_response[Sticker](res)
}

// fetch_sticker_packs lists standard sticker packs.
pub fn (this &ChannelClient) fetch_sticker_packs() ![]StickerPack {
	res := this.bc.raw_request(.get, '/sticker-packs', http.FetchConfig{})!
	return decode_response_list[StickerPack](res)
}

fn (this &ChannelClient) bind_messages(mut msgs []Message) []Message {
	for mut m in msgs {
		m.client = this.bc
	}
	return msgs
}
