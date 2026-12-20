module core

// MessageDeleteEvent represents a MESSAGE_DELETE gateway dispatch payload.
pub struct MessageDeleteEvent {
pub:
	id         string
	channel_id string
	guild_id   ?string
}

// MessageDeleteBulkEvent represents a MESSAGE_DELETE_BULK gateway dispatch payload.
pub struct MessageDeleteBulkEvent {
pub:
	ids        []string
	channel_id string
	guild_id   ?string
}

// MessageReactionEvent represents a MESSAGE_REACTION_ADD gateway dispatch payload.
pub struct MessageReactionEvent {
pub:
	user_id           ?string
	channel_id        string
	message_id        string
	guild_id          ?string
	member            ?GuildMember
	emoji             Emoji
	message_author_id ?string
	burst             ?bool
	burst_colors      ?[]string
	reaction_type     ?int @[json: 'type']
}

// MessageReactionRemoveAllEvent represents a MESSAGE_REACTION_REMOVE_ALL gateway dispatch payload.
pub struct MessageReactionRemoveAllEvent {
pub:
	channel_id string
	message_id string
	guild_id   ?string
}

// MessageReactionRemoveEmojiEvent represents a MESSAGE_REACTION_REMOVE_EMOJI gateway dispatch payload.
pub struct MessageReactionRemoveEmojiEvent {
pub:
	channel_id string
	message_id string
	guild_id   ?string
	emoji      Emoji
}

// MessagePollVoteEvent represents a MESSAGE_POLL_VOTE_ADD gateway dispatch payload.
pub struct MessagePollVoteEvent {
pub:
	user_id    string
	channel_id string
	message_id string
	guild_id   ?string
	answer_id  int
}

// MessageReactionRemoveEvent represents a MESSAGE_REACTION_REMOVE gateway dispatch payload.
pub struct MessageReactionRemoveEvent {
pub:
	user_id    ?string
	channel_id string
	message_id string
	guild_id   ?string
	emoji      Emoji
	member     ?GuildMember
}

// MessagePollVoteRemoveEvent represents a MESSAGE_POLL_VOTE_REMOVE gateway dispatch payload.
pub struct MessagePollVoteRemoveEvent {
pub:
	user_id    string
	channel_id string
	message_id string
	guild_id   ?string
	answer_id  int
}
