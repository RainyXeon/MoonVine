module core

import time
import strconv

// EmbedColor represents an embed color as either a 24-bit integer or a hex string.
pub type EmbedColor = int | string

// parse_hex_color parses a 6-digit hex color string (with optional #, 0x, or 0X prefix) into an integer.
pub fn parse_hex_color(hex string) !int {
	clean := hex.trim_space().trim_left('#').trim_string_left('0x').trim_string_left('0X')
	if clean.len != 6 {
		return error('invalid hex color "${hex}": expected 6 hex digits')
	}
	val := strconv.parse_int(clean, 16, 32) or {
		return error('invalid hex color "${hex}": ${err}')
	}
	return int(val)
}

// Embed represents a Discord rich embed object with immutable builder helpers.
pub struct Embed {
pub mut:
	title       ?string
	embed_type  ?string @[json: 'type']
	description ?string
	url         ?string
	timestamp   ?string
	color       ?int
	footer      ?EmbedFooter
	image       ?EmbedImage
	thumbnail   ?EmbedThumbnail
	video       ?EmbedVideo
	provider    ?EmbedProvider
	author      ?EmbedAuthor
	fields      ?[]EmbedField
}

// set_title returns a copy of e with its title set.
pub fn (e Embed) set_title(title string) Embed {
	return Embed{
		...e
		title: title
	}
}

// set_description returns a copy of e with its description set.
pub fn (e Embed) set_description(description string) Embed {
	return Embed{
		...e
		description: description
	}
}

// set_url returns a copy of e with its title URL set.
pub fn (e Embed) set_url(url string) Embed {
	return Embed{
		...e
		url: url
	}
}

// set_color accepts either an integer (e.g. 0x2B2D31) or a hex string (e.g. '#2B2D31').
pub fn (e Embed) set_color(color EmbedColor) !Embed {
	resolved := match color {
		int { color }
		string { parse_hex_color(color)! }
	}
	return Embed{
		...e
		color: resolved
	}
}

// set_timestamp returns a copy of e with its timestamp formatted as RFC 3339.
pub fn (e Embed) set_timestamp(t time.Time) Embed {
	return Embed{
		...e
		timestamp: t.format_rfc3339()
	}
}

// set_current_timestamp returns a copy of e with its timestamp set to the current UTC time.
pub fn (e Embed) set_current_timestamp() Embed {
	return Embed{
		...e
		timestamp: time.utc().format_rfc3339()
	}
}

// EmbedAuthorParams configures the author block in Embed.set_author.
@[params]
pub struct EmbedAuthorParams {
pub:
	name     string
	icon_url ?string
	url      ?string
}

// EmbedFooterParams configures the footer block in Embed.set_footer.
@[params]
pub struct EmbedFooterParams {
pub:
	text     string
	icon_url ?string
}

// set_author returns a copy of e with its author header set.
pub fn (e Embed) set_author(params EmbedAuthorParams) Embed {
	return Embed{
		...e
		author: EmbedAuthor{
			name:     params.name
			icon_url: params.icon_url
			url:      params.url
		}
	}
}

// set_footer returns a copy of e with its footer set.
pub fn (e Embed) set_footer(params EmbedFooterParams) Embed {
	return Embed{
		...e
		footer: EmbedFooter{
			text:     params.text
			icon_url: params.icon_url
		}
	}
}

// set_image returns a copy of e with its main image URL set.
pub fn (e Embed) set_image(url string) Embed {
	return Embed{
		...e
		image: EmbedImage{
			url: url
		}
	}
}

// set_thumbnail returns a copy of e with its thumbnail image URL set.
pub fn (e Embed) set_thumbnail(url string) Embed {
	return Embed{
		...e
		thumbnail: EmbedThumbnail{
			url: url
		}
	}
}

// add_field returns a copy of e with a new field appended.
pub fn (e Embed) add_field(name string, value string, inline bool) Embed {
	mut current := e.fields or { []EmbedField{} }.clone()
	current << EmbedField{
		name:   name
		value:  value
		inline: inline
	}
	return Embed{
		...e
		fields: current
	}
}

// set_fields returns a copy of e with its fields slice replaced.
pub fn (e Embed) set_fields(fields []EmbedField) Embed {
	return Embed{
		...e
		fields: fields
	}
}

// EmbedFooter represents the footer section of a Discord embed.
pub struct EmbedFooter {
pub:
	text           string
	icon_url       ?string
	proxy_icon_url ?string
}

// EmbedImage represents the main image media object of a Discord embed.
pub struct EmbedImage {
pub:
	url       string
	proxy_url ?string
	height    ?int
	width     ?int
}

// EmbedThumbnail represents the thumbnail media object of a Discord embed.
pub struct EmbedThumbnail {
pub:
	url       string
	proxy_url ?string
	height    ?int
	width     ?int
}

// EmbedVideo represents the video media object of a Discord embed.
pub struct EmbedVideo {
pub:
	url       ?string
	proxy_url ?string
	height    ?int
	width     ?int
}

// EmbedProvider represents the source provider metadata of a Discord embed.
pub struct EmbedProvider {
pub:
	name ?string
	url  ?string
}

// EmbedAuthor represents the author header of a Discord embed.
pub struct EmbedAuthor {
pub:
	name           string
	url            ?string
	icon_url       ?string
	proxy_icon_url ?string
}

// EmbedField represents a single name/value field inside a Discord embed.
pub struct EmbedField {
pub:
	name   string
	value  string
	inline ?bool
}
