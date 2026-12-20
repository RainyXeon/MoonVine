module core

import net.urllib

// Message represents a Discord message with optional client binding for convenience methods.
pub struct Message {
pub mut:
	client ?&Client @[skip]
pub:
	id                     string
	channel_id             string
	guild_id               ?string
	author                 User
	content                string
	timestamp              string
	edited_timestamp       ?string
	tts                    bool
	mention_everyone       bool
	mentions               []User
	mention_roles          []string
	mention_channels       ?[]ChannelMention
	attachments            []Attachment
	embeds                 []Embed
	reactions              ?[]Reaction
	nonce                  ?string
	pinned                 bool
	webhook_id             ?string
	message_type           int @[json: 'type']
	activity               ?MessageActivity
	application            ?Application
	application_id         ?string
	flags                  ?int
	message_reference      ?MessageReference
	message_snapshots      ?[]MessageSnapshot
	referenced_message     ?&Message
	interaction_metadata   ?MessageInteractionMetadata
	thread                 ?Channel
	components             ?[]MessageComponent
	sticker_items          ?[]StickerItem
	position               ?int
	role_subscription_data ?RoleSubscriptionData
	resolved               ?ResolvedData
	poll                   ?Poll
	call                   ?MessageCall
}

// MessagePayload accepts either plain message text or full CreateMessageParams.
pub type MessagePayload = string | CreateMessageParams
// MessageEditPayload accepts either replacement text or full EditMessageParams.
pub type MessageEditPayload = string | EditMessageParams

fn (p MessagePayload) to_params() CreateMessageParams {
	return match p {
		string {
			CreateMessageParams{
				content: p
			}
		}
		CreateMessageParams {
			p
		}
	}
}

fn (p MessageEditPayload) to_params() EditMessageParams {
	return match p {
		string {
			EditMessageParams{
				content: p
			}
		}
		EditMessageParams {
			p
		}
	}
}

// send posts a new message to the same channel as m.
pub fn (m &Message) send(payload MessagePayload) !Message {
	c := m.client or { return error('Message is not bound to a Client') }
	return c.channels.send_message(m.channel_id, payload.to_params())
}

// reply posts a message replying to m by setting message_reference if omitted.
pub fn (m &Message) reply(payload MessagePayload) !Message {
	c := m.client or { return error('Message is not bound to a Client') }
	mut params := payload.to_params()
	if params.message_reference == none {
		params.message_reference = MessageReference{
			message_id: m.id
			channel_id: m.channel_id
			guild_id:   m.guild_id
		}
	}
	return c.channels.send_message(m.channel_id, params)
}

// edit modifies m's content or attachments.
pub fn (m &Message) edit(payload MessageEditPayload) !Message {
	c := m.client or { return error('Message is not bound to a Client') }
	return c.channels.edit_message(m.channel_id, m.id, payload.to_params())
}

// reply_with posts a reply to m using full CreateMessageParams.
pub fn (m &Message) reply_with(params CreateMessageParams) !Message {
	c := m.client or { return error('Message is not bound to a Client') }
	mut p := params
	if p.message_reference == none {
		p.message_reference = MessageReference{
			message_id: m.id
			channel_id: m.channel_id
			guild_id:   m.guild_id
		}
	}
	return c.channels.send_message(m.channel_id, p)
}

// edit_with modifies m using full EditMessageParams.
pub fn (m &Message) edit_with(params EditMessageParams) !Message {
	c := m.client or { return error('Message is not bound to a Client') }
	return c.channels.edit_message(m.channel_id, m.id, params)
}

// delete removes m from its channel.
pub fn (m &Message) delete() ! {
	c := m.client or { return error('Message is not bound to a Client') }
	c.channels.delete_message(m.channel_id, m.id)!
}

// react adds the current user's emoji reaction to m.
pub fn (m &Message) react(emoji string) ! {
	c := m.client or { return error('Message is not bound to a Client') }
	c.channels.create_reaction(m.channel_id, m.id, emoji)!
}

// remove_reaction removes the current user's emoji reaction from m.
pub fn (m &Message) remove_reaction(emoji string) ! {
	c := m.client or { return error('Message is not bound to a Client') }
	c.channels.delete_own_reaction(m.channel_id, m.id, emoji)!
}

// pin pins m in its channel.
pub fn (m &Message) pin() ! {
	c := m.client or { return error('Message is not bound to a Client') }
	c.channels.pin_message(m.channel_id, m.id)!
}

// unpin unpins m from its channel.
pub fn (m &Message) unpin() ! {
	c := m.client or { return error('Message is not bound to a Client') }
	c.channels.unpin_message(m.channel_id, m.id)!
}

// crosspost publishes m from an announcement channel to following channels.
pub fn (m &Message) crosspost() !Message {
	c := m.client or { return error('Message is not bound to a Client') }
	return c.channels.crosspost_message(m.channel_id, m.id)
}

// in_guild reports whether m was sent in a guild channel.
pub fn (m &Message) in_guild() bool {
	return m.guild_id != none
}

// MessageActivity describes a rich presence activity invite attached to a message.
pub struct MessageActivity {
pub:
	activity_type int @[json: 'type']
	party_id      ?string
}

// MessageReference identifies a message referenced by a reply or forward.
pub struct MessageReference {
pub:
	reference_type     ?int @[json: 'type']
	message_id         ?string
	channel_id         ?string
	guild_id           ?string
	fail_if_not_exists ?bool
}

// MessageSnapshot wraps forwarded message data attached to a message.
pub struct MessageSnapshot {
pub:
	message MessageSnapshotData
}

// MessageSnapshotData contains the subset of fields captured in a forwarded message snapshot.
pub struct MessageSnapshotData {
pub:
	message_type     int @[json: 'type']
	content          string
	embeds           []Embed
	attachments      []Attachment
	timestamp        string
	edited_timestamp ?string
	flags            ?int
	mentions         []User
	mention_roles    []string
	sticker_items    ?[]StickerItem
	components       ?[]MessageComponent
}

// MessageInteractionMetadata describes the interaction that triggered a message.
pub struct MessageInteractionMetadata {
pub:
	id                             string
	interaction_type               int @[json: 'type']
	user                           User
	authorizing_integration_owners map[string]string
	original_response_message_id   ?string
	target_user                    ?User
	target_message_id              ?string
}

// MessageComponent represents an interactive message or Components V2 layout element.
pub struct MessageComponent {
pub:
	component_type int @[json: 'type']
	id             ?int
	custom_id      ?string
	disabled       ?bool
	style          ?int
	label          ?string
	emoji          ?Emoji
	url            ?string
	sku_id         ?string
	options        ?[]SelectOption
	channel_types  ?[]int
	placeholder    ?string
	default_values ?[]SelectDefaultValue
	min_values     ?int
	max_values     ?int
	min_length     ?int
	max_length     ?int
	required       ?bool
	value          ?string
	components     ?[]MessageComponent
	// Components V2 fields
	items        ?[]MediaGalleryItem
	media        ?UnfurledMediaItem
	description  ?string
	spoiler      ?bool
	accessory    ?&MessageComponent
	content      ?string
	divider      ?bool
	spacing      ?int
	accent_color ?int
	file         ?UnfurledMediaItem
	name         ?string
	size         ?int
}

// MessageCall describes a voice or video call associated with a DM message.
pub struct MessageCall {
pub:
	participants    []string
	ended_timestamp ?string
}

// MessageQueryParams specifies pagination filters for fetching channel messages.
pub struct MessageQueryParams {
pub mut:
	around ?string
	before ?string
	after  ?string
	limit  ?int
}

// query encodes message pagination filters into a URL query string.
pub fn (params MessageQueryParams) query() string {
	mut pairs := []string{}
	if value := params.around { pairs << 'around=${urllib.query_escape(value)}' }
	if value := params.before { pairs << 'before=${urllib.query_escape(value)}' }
	if value := params.after { pairs << 'after=${urllib.query_escape(value)}' }
	if value := params.limit { pairs << 'limit=${value}' }
	return if pairs.len > 0 { '?${pairs.join('&')}' } else { '' }
}

// CreateMessageParams configures a channel message or interaction callback payload.
pub struct CreateMessageParams {
pub mut:
	// Shared message & interaction response fields
	content          ?string
	tts              ?bool
	embeds           ?[]Embed
	allowed_mentions ?AllowedMentions
	components       ?[]MessageComponent
	attachments      ?[]PartialAttachment
	flags            ?int
	poll             ?Poll

	// Channel message-specific fields
	nonce             ?string
	message_reference ?MessageReference
	sticker_ids       ?[]string
	enforce_nonce     ?bool

	// Interaction callback-specific fields (Autocomplete & Modal)
	choices   ?[]ApplicationCommandOptionChoice
	custom_id ?string
	title     ?string
}

// EditMessageParams configures updates to an existing message.
pub struct EditMessageParams {
pub mut:
	content          ?string
	embeds           ?[]Embed
	flags            ?int
	allowed_mentions ?AllowedMentions
	components       ?[]MessageComponent
	attachments      ?[]PartialAttachment
}

// AllowedMentions controls which user, role, or everyone mentions trigger notifications.
pub struct AllowedMentions {
pub mut:
	parse        ?[]string // Valid values: "roles", "users", "everyone"
	roles        ?[]string
	users        ?[]string
	replied_user ?bool
}

// PartialAttachment references an uploaded attachment when creating or editing a message.
pub struct PartialAttachment {
pub mut:
	id          string
	filename    ?string
	description ?string
}

// MessageReactionQueryParams specifies filters for listing users who reacted to a message.
pub struct MessageReactionQueryParams {
pub mut:
	reaction_type ?int @[json: 'type'] // 0 = normal, 1 = burst
	after         ?string
	limit         ?int
}

// MessageReactionUsers wraps the users returned by a message reaction query.
pub struct MessageReactionUsers {
pub:
	users []User
}

// ComponentType enumerates Discord interactive message component type codes.
pub enum ComponentType {
	action_row         = 1
	button             = 2
	string_select      = 3
	text_input         = 4
	user_select        = 5
	role_select        = 6
	mentionable_select = 7
	channel_select     = 8
}

// ButtonStyle enumerates Discord button visual style codes.
pub enum ButtonStyle {
	primary   = 1
	secondary = 2
	success   = 3
	danger    = 4
	link      = 5
	premium   = 6
}

// action_row constructs an action row component containing components.
pub fn action_row(components []MessageComponent) MessageComponent {
	return MessageComponent{
		component_type: int(ComponentType.action_row)
		components:     components
	}
}

// button constructs a non-link button component with the given style, label, and custom_id.
pub fn button(style ButtonStyle, label string, custom_id string) MessageComponent {
	return MessageComponent{
		component_type: int(ComponentType.button)
		style:          int(style)
		label:          label
		custom_id:      custom_id
	}
}

// link_button constructs a link button component opening url.
pub fn link_button(label string, url string) MessageComponent {
	return MessageComponent{
		component_type: int(ComponentType.button)
		style:          int(ButtonStyle.link)
		label:          label
		url:            url
	}
}
