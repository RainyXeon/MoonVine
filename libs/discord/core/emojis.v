module core

import json2
import net.http

// Emoji represents a standard or custom Discord emoji.
pub struct Emoji {
pub:
	id             ?string
	name           ?string
	roles          ?[]string
	user           ?User
	require_colons ?bool
	managed        ?bool
	animated       ?bool
	available      ?bool
}

// CreateGuildEmojiParams configures creation of a custom guild emoji.
pub struct CreateGuildEmojiParams {
pub mut:
	name  string
	image ImageData // Data URI scheme (e.g. data:image/png;base64,...)
	roles ?[]string
}

// ModifyGuildEmojiParams configures updates to a custom guild emoji.
pub struct ModifyGuildEmojiParams {
pub mut:
	name  ?string
	roles ?[]string
}

// EmojiClient provides REST methods for managing custom emojis in a guild.
pub struct EmojiClient {
pub:
	endpoint string = '/guilds'
pub mut:
	bc &Client
}

// new_emoji_client constructs an EmojiClient attached to bc.
pub fn new_emoji_client(bc &Client) &EmojiClient {
	return &EmojiClient{
		bc: bc
	}
}

// fetch_all lists all custom emojis in guild_id.
pub fn (this &EmojiClient) fetch_all(guild_id string) ![]Emoji {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/emojis', http.FetchConfig{})!
	return decode_response_list[Emoji](res)
}

// fetch retrieves a single custom emoji by ID from guild_id.
pub fn (this &EmojiClient) fetch(guild_id string, emoji_id string) !Emoji {
	res := this.bc.raw_request(.get, '${this.endpoint}/${guild_id}/emojis/${emoji_id}', http.FetchConfig{})!
	return decode_response[Emoji](res)
}

// create uploads a new custom emoji to guild_id.
pub fn (this &EmojiClient) create(guild_id string, data CreateGuildEmojiParams, reason ?string) !Emoji {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.post, '${this.endpoint}/${guild_id}/emojis', http.FetchConfig{
		header: header
		data:   json2.encode(data)
	})!
	return decode_response[Emoji](res)
}

// edit updates a custom emoji's name or allowed roles.
pub fn (this &EmojiClient) edit(guild_id string, emoji_id string, data ModifyGuildEmojiParams, reason ?string) !Emoji {
	header := audit_reason_header(reason)!
	res := this.bc.raw_request(.patch, '${this.endpoint}/${guild_id}/emojis/${emoji_id}', http.FetchConfig{
		header: header
		data:   json2.encode(data)
	})!
	return decode_response[Emoji](res)
}

// delete deletes a custom emoji from guild_id.
pub fn (this &EmojiClient) delete(guild_id string, emoji_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${guild_id}/emojis/${emoji_id}', http.FetchConfig{})!
	check_response(res)!
}
