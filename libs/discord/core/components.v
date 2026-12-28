module core

import sync
import libs.lru_cache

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
pub fn button(style ButtonStyle, label string, custom_id string, disabled bool) MessageComponent {
	return MessageComponent{
		component_type: int(ComponentType.button)
		style:          int(style)
		label:          label
		custom_id:      custom_id
		disabled:       disabled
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

pub struct ComponentsClient {
pub mut:
	cache lru_cache.Cache[string, &ComponentsCollector] = lru_cache.Cache[string, &ComponentsCollector]{
		max_entries: lru_cache.unlimited_cache_entries
	}
}

pub fn (mut this ComponentsClient) create_button_collector(
	message_id string,
	component_type ComponentType,
	ttl_ms i64,
	filter fn (ix InteractionCreateEvent) !bool
) !&ComponentsCollector {
	this.stop_button_collector(message_id)!

	mut data := &ComponentsCollector{
		message_id:     message_id
		component_type: component_type
		ttl_ms:         ttl_ms
		filter:         filter
	}

	this.cache.set(message_id, data)

	if ttl_ms > 0 {
		set_timeout(fn [mut this, mut data] () {
			this.stop_collector_instance(mut data) or {}
		}, ttl_ms)
	}

	return data
}

pub fn (mut this ComponentsClient) stop_button_collector(message_id string) ! {
	mut comp := this.cache.get(message_id) or { return }
	this.stop_collector_instance(mut comp)!
}

// Internal stop tied to a specific collector instance
fn (mut this ComponentsClient) stop_collector_instance(mut comp ComponentsCollector) ! {
	comp.end_events_mtx.lock()
	if comp.stopped {
		comp.end_events_mtx.@unlock()
		return
	}
	comp.stopped = true
	callbacks := comp.end_events.clone()
	// Clear references immediately so GC can reclaim callback closures
	comp.end_events.clear()
	comp.end_events_mtx.@unlock()

	comp.collect_events_mtx.lock()
	comp.collect_events.clear()
	comp.collect_events_mtx.@unlock()

	// Only delete from cache if the cache still points to THIS exact instance
	if current := this.cache.get(comp.message_id) {
		if current == comp {
			this.cache.delete(comp.message_id)
		}
	}

	for _, ev_function in callbacks {
		ev_function()!
	}
}

pub type ComponentsCollectorFunction = fn (ix InteractionCreateEvent) !
pub type ComponentsEndEventsFunction = fn () !

// Clear references immediately so GC can reclaim callback closures
pub struct ComponentsCollector {
mut:
	stopped  bool
	event_id i64
pub:
	message_id         string
	component_type     ComponentType
	ttl_ms             i64
	filter             fn (ix InteractionCreateEvent) !bool = fn (ix InteractionCreateEvent) !bool {
		return true
	}
	collect_events_mtx sync.Mutex
	end_events_mtx     sync.Mutex
pub mut:
	collect_events []ComponentsCollectorFunction
	end_events     []ComponentsEndEventsFunction
}

pub fn (mut this ComponentsCollector) on_collect(func ComponentsCollectorFunction) {
	this.collect_events_mtx.lock()
	defer {
		this.collect_events_mtx.@unlock()
	}
	this.collect_events << func
}

pub fn (mut this ComponentsCollector) on_end(func ComponentsEndEventsFunction) {
	this.end_events_mtx.lock()
	defer {
		this.end_events_mtx.@unlock()
	}
	this.end_events << func
}
