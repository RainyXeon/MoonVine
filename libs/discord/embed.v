module discord

import time
import strconv

pub type EmbedColor = int | string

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

pub fn (e Embed) set_title(title string) Embed {
	return Embed{
		...e
		title: title
	}
}

pub fn (e Embed) set_description(description string) Embed {
	return Embed{
		...e
		description: description
	}
}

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

pub fn (e Embed) set_timestamp(t time.Time) Embed {
	return Embed{
		...e
		timestamp: t.format_rfc3339()
	}
}

pub fn (e Embed) set_current_timestamp() Embed {
	return Embed{
		...e
		timestamp: time.utc().format_rfc3339()
	}
}

@[params]
pub struct EmbedAuthorParams {
pub:
	name     string
	icon_url ?string
	url      ?string
}

@[params]
pub struct EmbedFooterParams {
pub:
	text     string
	icon_url ?string
}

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

pub fn (e Embed) set_footer(params EmbedFooterParams) Embed {
	return Embed{
		...e
		footer: EmbedFooter{
			text:     params.text
			icon_url: params.icon_url
		}
	}
}

pub fn (e Embed) set_image(url string) Embed {
	return Embed{
		...e
		image: EmbedImage{
			url: url
		}
	}
}

pub fn (e Embed) set_thumbnail(url string) Embed {
	return Embed{
		...e
		thumbnail: EmbedThumbnail{
			url: url
		}
	}
}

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

pub fn (e Embed) set_fields(fields []EmbedField) Embed {
	return Embed{
		...e
		fields: fields
	}
}

pub struct EmbedFooter {
pub:
	text           string
	icon_url       ?string
	proxy_icon_url ?string
}

pub struct EmbedImage {
pub:
	url       string
	proxy_url ?string
	height    ?int
	width     ?int
}

pub struct EmbedThumbnail {
pub:
	url       string
	proxy_url ?string
	height    ?int
	width     ?int
}

pub struct EmbedVideo {
pub:
	url       ?string
	proxy_url ?string
	height    ?int
	width     ?int
}

pub struct EmbedProvider {
pub:
	name ?string
	url  ?string
}

pub struct EmbedAuthor {
pub:
	name           string
	url            ?string
	icon_url       ?string
	proxy_icon_url ?string
}

pub struct EmbedField {
pub:
	name   string
	value  string
	inline ?bool
}
