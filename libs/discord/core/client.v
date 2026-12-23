module core

import net.http
import net.websocket
import sync
import time
import x.json2
import rand.seed
import rand.wyrand

// LobbyMemberInput describes a member entry when creating or modifying a Discord lobby.
pub struct LobbyMemberInput {
pub mut:
	id       string
	metadata ?map[string]string
	flags    ?int // e.g., 1 << 0 (CAN_LINK_LOBBY)
}

// CreateLobbyParams configures a new Discord lobby creation request.
pub struct CreateLobbyParams {
pub mut:
	metadata             ?map[string]string
	members              ?[]LobbyMemberInput
	idle_timeout_seconds ?int // 5 to 604800 seconds (7 days)
}

// ModifyLobbyParams configures updates to an existing Discord lobby.
pub struct ModifyLobbyParams {
pub mut:
	metadata             ?map[string]string
	members              ?[]LobbyMemberInput
	idle_timeout_seconds ?int
}

// Client is the top-level Discord REST and Gateway client holding sub-clients and event handlers.
@[heap]
pub struct Client {
	api_base_url string = 'https://discord.com/api'
	api_version  string = '10'
mut:
	token            string
	gateway_intents  u32 = GatewayIntent.default_non_privileged()
	user_token       bool
	base_url         string
	gateway_endpoint string
	events_mutex     sync.RwMutex
	next_listener_id u64 = 1
	last_listener    u64
	listener_ids     map[string][]u64
pub mut:
	events          GatewayEvents
	components      ComponentsClient
	application     &ApplicationClient    = unsafe { nil }
	users           &UserClient           = unsafe { nil }
	channels        &ChannelClient        = unsafe { nil }
	guilds          &GuildClient          = unsafe { nil }
	invites         &InviteClient         = unsafe { nil }
	webhooks        &WebhookClient        = unsafe { nil }
	entitlements    &EntitlementClient    = unsafe { nil }
	auto_moderation &AutoModerationClient = unsafe { nil }
	emojis          &EmojiClient          = unsafe { nil }
	gateway         &GatewayClient        = unsafe { nil }
	interactions    &InteractionClient    = unsafe { nil }
	ws              &websocket.Client     = unsafe { nil }
}

// new_class_bot_client initializes a Client with all REST sub-clients attached.
pub fn new_class_bot_client() &Client {
	mut bc := &Client{
		components: ComponentsClient{}
	}
	bc.application = new_application_client(bc)
	bc.users = new_user_client(bc)
	bc.channels = new_channel_client(bc)
	bc.guilds = new_guild_client(bc)
	bc.invites = new_invite_client(bc)
	bc.webhooks = new_webhook_client(bc)
	bc.entitlements = new_entitlement_client(bc)
	bc.auto_moderation = new_auto_moderation_client(bc)
	bc.emojis = new_emoji_client(bc)
	bc.interactions = new_interaction_client(bc)
	return bc
}

// api_url returns the versioned Discord REST API base URL.
pub fn (this Client) api_url() string {
	return '${this.api_base_url}/v${this.api_version}'
}

// api_base overrides the REST API base URL used for subsequent requests.
pub fn (mut this Client) api_base(url string) &Client {
	this.base_url = url.trim_right('/')
	return this
}

// intents configures the Gateway intents bitmask used during IDENTIFY.
pub fn (mut this Client) intents(intents u32) &Client {
	this.gateway_intents = intents
	return this
}

// login configures bot token authentication for REST and Gateway requests.
pub fn (mut this Client) login(token string) &Client {
	return this.setup_auth(token, false)
}

// login_user configures user Bearer token authentication for REST-only requests.
pub fn (mut this Client) login_user(token string) &Client {
	return this.setup_auth(token, true)
}

fn (mut this Client) setup_auth(token string, is_user bool) &Client {
	this.token = token
	this.user_token = is_user
	return this
}

// connect opens the Gateway connection and loops with exponential backoff on reconnectable disconnects.
pub fn (mut this Client) connect() !&Client {
	this.gateway = new_gateway(this, this.gateway_intents)
	this.gateway.listener.events = this.events

	if this.user_token {
		return error('Cannot connect: user tokens only support HTTP requests, not the Gateway.')
	}

	if this.token == '' {
		return error('Cannot connect: missing token. Call login() first.')
	}

	for {
		this.gateway.listener.last_error = none
		target_url := if this.gateway.session_id != '' && this.gateway.resume_gateway_url != '' {
			this.gateway.resume_gateway_url
		} else {
			info := this.fetch_gateway() or {
				this.gateway.set_state(.reconnecting)
				this.gateway.listener.emit_error(GatewayError{
					message: 'Failed to fetch gateway: ${err}'
				})
				backoff_sec := this.calculate_backoff()
				this.gateway.listener.emit_debug('Failed to fetch gateway (${err}); retrying in ${backoff_sec}s')
				this.gateway.reconnect_attempt++
				time.sleep(backoff_sec * time.second)
				continue
			}
			info.url
		}

		this.ws = this.gateway.listener.connect(target_url) or {
			this.gateway.set_state(.reconnecting)
			this.gateway.listener.emit_error(GatewayError{
				message: 'Connect failed: ${err}'
			})
			backoff_sec := this.calculate_backoff()
			this.gateway.listener.emit_debug('Connect failed (${err}); retrying in ${backoff_sec}s')
			this.gateway.reconnect_attempt++
			time.sleep(backoff_sec * time.second)
			continue
		}

		spawn this.start_heartbeat_loop()
		this.gateway.listener.listen(mut this.ws) or {}

		if this.gateway.get_state() == .closed {
			if err := this.gateway.listener.last_error {
				if err.code != 1000 {
					return error('${err}')
				}
			}
			break
		}

		backoff_sec := this.calculate_backoff()
		this.gateway.listener.emit_debug('Reconnecting in ${backoff_sec}s...')
		time.sleep(backoff_sec * time.second)
	}

	return this
}

// connect_once opens a single Gateway connection session without automatic reconnection.
pub fn (mut this Client) connect_once() ! {
	this.connect_gateway_once()!
	spawn this.start_heartbeat_loop()
	this.gateway.listener.listen(mut this.ws) or {
		if this.gateway.state !in [.reconnecting, .closed] {
			return err
		}
	}
}

fn (mut this Client) connect_gateway_once() ! {
	if this.user_token {
		return error('Cannot connect: user tokens only support HTTP requests, not the Gateway.')
	}
	if this.token == '' {
		return error('Cannot connect: missing token. Call login() first.')
	}
	this.gateway = new_gateway(this, this.gateway_intents)
	this.gateway.listener.events = this.events
	this.gateway.listener.last_error = none

	target_url := if this.gateway.session_id != '' && this.gateway.resume_gateway_url != '' {
		this.gateway.resume_gateway_url
	} else {
		info := this.fetch_gateway() or {
			this.gateway.set_state(.reconnecting)
			return error('Failed to fetch Gateway URL: ${err}')
		}
		info.url
	}

	this.ws = this.gateway.listener.connect(target_url)!
}

fn (this &Client) calculate_backoff() int {
	return if this.gateway.reconnect_attempt > 5 {
		30
	} else {
		1 << this.gateway.reconnect_attempt
	}
}

fn (mut this Client) start_heartbeat_loop() {
	for this.gateway.get_heartbeat_interval() <= 0
		&& this.gateway.get_state() !in [.closed, .reconnecting] {
		time.sleep(50 * time.millisecond)
	}
	if this.gateway.get_state() in [.closed, .reconnecting] {
		return
	}

	interval := this.gateway.get_heartbeat_interval()
	mut rng := wyrand.WyRandRNG{}
	rng.seed(seed.time_seed_array(2))
	jitter_ms := int(rng.u64() % u64(interval))

	this.gateway.listener.emit_debug('Heartbeat loop started (interval: ${interval}ms, jitter: ${jitter_ms}ms)')
	time.sleep(jitter_ms * time.millisecond)

	for this.gateway.get_state() !in [.closed, .reconnecting] {
		this.gateway.listener.heartbeat(mut this.ws, time.now().unix_milli()) or {
			this.gateway.listener.emit_error(GatewayError{
				message: 'Heartbeat error: ${err}'
			})
			break
		}
		time.sleep(250 * time.millisecond)
	}
	this.gateway.listener.emit_debug('Heartbeat loop stopped (state: ${this.gateway.get_state()})')
}

// fetch_lobby retrieves a Discord lobby by ID.
pub fn (this &Client) fetch_lobby(lobby_id string) !Lobby {
	res := this.raw_request(.get, '/lobbies/${lobby_id}', http.FetchConfig{})!
	return decode_response[Lobby](res)
}

// create_lobby creates a new Discord lobby.
pub fn (this &Client) create_lobby(data CreateLobbyParams) !Lobby {
	res := this.raw_request(.post, '/lobbies', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[Lobby](res)
}

// edit_lobby modifies an existing Discord lobby.
pub fn (this &Client) edit_lobby(lobby_id string, data ModifyLobbyParams) !Lobby {
	res := this.raw_request(.patch, '/lobbies/${lobby_id}', http.FetchConfig{
		data: json2.encode(data)
	})!
	return decode_response[Lobby](res)
}

// delete_lobby deletes a Discord lobby by ID.
pub fn (this &Client) delete_lobby(lobby_id string) ! {
	res := this.raw_request(.delete, '/lobbies/${lobby_id}', http.FetchConfig{})!
	check_response(res)!
}

// emit_debug dispatches a debug log message to all registered on_debug handlers.
pub fn (this &Client) emit_debug(msg string) {
	if this.events.on_debug.len > 0 {
		ev := GatewayDebugEvent{
			message: msg
		}
		for handler in this.events.on_debug {
			handler(ev)
		}
	}
}

fn (this &Client) emit_http_debug(msg string) {
	this.emit_debug('[HTTP]: ${msg}')
}

// raw_request sends an authenticated HTTP request to a Discord API route and logs timing/status via debug handlers.
pub fn (mut this Client) raw_request(method http.Method, route string, override_config http.FetchConfig) !http.Response {
	if this.token.len == 0 {
		this.emit_http_debug('Request aborted (${method.str().to_upper()} ${route}): BOT_TOKEN_NOT_FOUND')
		return error('BOT_TOKEN_NOT_FOUND')
	}

	mut header := http.new_header()
	header.add(.content_type, 'application/json')
	header.add(.authorization, if auth := override_config.header.get(.authorization) {
		auth
	} else if this.user_token {
		'Bearer ' + this.token
	} else {
		'Bot ' + this.token
	})

	base_fetch_config := http.FetchConfig{
		url:    if this.base_url != '' { this.base_url + route } else { this.api_url() + route }
		method: method
		header: header
	}

	final_cfg := merge_fetch_config(base_fetch_config, override_config) or {
		this.emit_http_debug('Failed to merge fetch config (${method.str().to_upper()} ${route}): ${err}')
		return err
	}

	method_str := final_cfg.method.str().to_upper()
	body_info := if final_cfg.data.len > 0 { ' (${final_cfg.data.len} bytes)' } else { '' }
	this.emit_http_debug('-> ${method_str} ${final_cfg.url}${body_info}')

	sw := time.new_stopwatch()
	res := http.fetch(final_cfg) or {
		this.emit_http_debug('!! ${method_str} ${final_cfg.url} failed (${sw.elapsed().milliseconds()}ms): ${err}')
		return err
	}

	elapsed_ms := sw.elapsed().milliseconds()
	this.emit_http_debug('<- ${res.status_code} ${res.status_msg} ${method_str} ${final_cfg.url} (${elapsed_ms}ms, ${res.body.len} bytes)')
	if res.status_code == 429 {
		retry_after := res.header.get_custom('Retry-After') or { '' }
		bucket := res.header.get_custom('X-RateLimit-Bucket') or { '' }
		this.emit_http_debug('Rate limited on ${method_str} ${final_cfg.url} (retry_after: ${retry_after}, bucket: ${bucket})')
	} else if res.status_code >= 400 {
		this.emit_http_debug('Error response (${res.status_code}) on ${method_str} ${final_cfg.url}: ${res.body}')
	}

	return res
}

// merge_fetch_config merges override fields, headers, and cookies onto base.
pub fn merge_fetch_config(base http.FetchConfig, override http.FetchConfig) !http.FetchConfig {
	mut merged_cookies := base.cookies.clone()
	for k, v in override.cookies {
		merged_cookies[k] = v
	}

	mut merged_header := base.header
	for key in override.header.keys() {
		vals := override.header.custom_values(key)
		for i, val in vals {
			if i == 0 {
				merged_header.set_custom(key, val)!
			} else {
				merged_header.add_custom(key, val)!
			}
		}
	}

	return http.FetchConfig{
		...base
		url:            if override.url != '' { override.url } else { base.url }
		method:         if override.method != .get { override.method } else { base.method }
		data:           if override.data != '' { override.data } else { base.data }
		user_agent:     if override.user_agent != '' {
			override.user_agent
		} else {
			base.user_agent
		}
		verbose:        override.verbose || base.verbose
		allow_redirect: override.allow_redirect
		max_retries:    if override.max_retries != 0 {
			override.max_retries
		} else {
			base.max_retries
		}
		read_timeout:   if override.read_timeout != 0 {
			override.read_timeout
		} else {
			base.read_timeout
		}
		write_timeout:  if override.write_timeout != 0 {
			override.write_timeout
		} else {
			base.write_timeout
		}
		enable_http2:   override.enable_http2 || base.enable_http2
		header:         merged_header
		cookies:        merged_cookies
	}
}
