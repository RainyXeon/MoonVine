module core

import net.http
import json2
import libs.lru_cache
import sync

// User represents a Discord user account.
pub struct User {
pub:
	id                     string
	username               string
	discriminator          string
	global_name            ?string
	avatar                 ?string
	bot                    ?bool
	system                 ?bool
	mfa_enabled            ?bool
	banner                 ?string
	accent_color           ?int
	locale                 ?string
	verified               ?bool
	email                  ?string
	flags                  ?int
	premium_type           ?int
	public_flags           ?int
	avatar_decoration_data ?AvatarDecorationData
	collectibles           ?Collectibles
	primary_guild          ?UserPrimaryGuild
}

// AvatarDecorationData describes a user's avatar decoration asset and SKU.
pub struct AvatarDecorationData {
pub:
	asset  string
	sku_id string
}

// Collectibles holds profile collectible items equipped by a user.
pub struct Collectibles {
pub:
	nameplate ?Nameplate
}

// Nameplate describes a user's equipped profile nameplate collectible.
pub struct Nameplate {
pub:
	sku_id  string
	asset   string
	label   string
	palette string
}

// UserPrimaryGuild describes the guild tag and badge displayed on a user's profile.
pub struct UserPrimaryGuild {
pub:
	identity_guild_id ?string
	identity_enabled  ?bool
	tag               ?string
	badge             ?string
}

// Connection represents an external account linked to a Discord user.
pub struct Connection {
pub:
	id            string
	name          string
	service_type  string @[json: 'type']
	revoked       ?bool
	integrations  ?[]Integration
	verified      bool
	friend_sync   bool
	show_activity bool
	two_way_link  bool
	visibility    int
}

// EditUserMeParams configures updates to the authenticated user's profile.
pub struct EditUserMeParams {
pub mut:
	username ?string
	avatar   ?ImageData
	banner   ?ImageData
}

// UserClient manages the user cache and REST operations under /users.
@[heap]
pub struct UserClient {
pub:
	endpoint string = '/users'
pub mut:
	cache            lru_cache.Cache[string, User] = lru_cache.Cache[string, User]{}
	me               UserClientCurrent
	identity_profile &ApplicationClientIdentityProfile = unsafe { nil }
	bc               &Client
}

// upsert stores user in the cache and refreshes me if the IDs match.
pub fn (mut u UserClient) upsert(user User) {
	u.cache.set(user.id, user)
	if me := u.me.get_cached() {
		if me.id == user.id {
			u.me.set_cached(user)
		}
	}
}

// new_user_client constructs a UserClient attached to bc.
pub fn new_user_client(bc &Client) &UserClient {
	mut users := &UserClient{
		bc: bc
		me: UserClientCurrent{}
	}
	users.me.users = users
	users.identity_profile = new_application_client_identity_profile(users)
	return users
}

// get returns a cached user by ID, if present.
pub fn (mut this UserClient) get(user_id string) ?User {
	return this.cache.get(user_id)
}

// fetch returns a cached user if available, otherwise fetches it from Discord.
pub fn (mut this UserClient) fetch(user_id string) !User {
	if cached := this.cache.get(user_id) {
		return cached
	}
	return this.fetch_force(user_id)
}

// fetch_force fetches a user from Discord and updates the cache.
pub fn (mut this UserClient) fetch_force(user_id string) !User {
	res := this.bc.raw_request(.get, '${this.endpoint}/${user_id}', http.FetchConfig{})!
	user := decode_response[User](res)!
	this.upsert(user)
	return user
}

// create_dm opens a 1-on-1 DM channel with recipient_id, returning a cached one if present.
pub fn (mut this UserClient) create_dm(recipient_id string) !Channel {
	// Return an existing cached 1-on-1 DM channel if already open
	this.bc.channels.cache.mutex.rlock()
	for _, ch in this.bc.channels.cache.data {
		if ch.channel_type == 1 {
			if recipients := ch.recipients {
				if recipients.len == 1 && recipients[0].id == recipient_id {
					this.bc.channels.cache.mutex.runlock()
					mut existing := ch
					existing.client = this.bc
					return existing
				}
			}
		}
	}
	this.bc.channels.cache.mutex.runlock()

	res := this.bc.raw_request(.post, '${this.endpoint}/@me/channels', http.FetchConfig{
		data: json2.encode({
			'recipient_id': recipient_id
		})
	})!
	mut ch := decode_response[Channel](res)!
	ch.client = this.bc
	if recipients := ch.recipients {
		for user in recipients {
			this.upsert(user)
		}
	}
	this.bc.channels.cache.set(ch.id, ch)
	return ch
}

// leave_guild leaves guild_id and evicts related guild, channel, and member cache entries.
pub fn (mut this UserClient) leave_guild(guild_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/@me/guilds/${guild_id}', http.FetchConfig{})!
	check_response(res)!
	this.bc.guilds.cache.delete(guild_id)
	this.bc.channels.delete_by_guild(guild_id)
	this.bc.guilds.delete_members_by_guild(guild_id)
}

// UserClientCurrent caches and manages REST operations for the authenticated user (/users/@me).
pub struct UserClientCurrent {
pub mut:
	cache ?User
	users &UserClient = unsafe { nil }
	data  User
	mutex sync.RwMutex
}

// get_cached returns the cached authenticated user in a thread-safe manner.
pub fn (mut c UserClientCurrent) get_cached() ?User {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.cache
}

// set_cached updates the cached authenticated user in a thread-safe manner.
pub fn (mut c UserClientCurrent) set_cached(user ?User) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.cache = user
}

// fetch returns the cached authenticated user if available, otherwise fetches /users/@me.
pub fn (mut this UserClientCurrent) fetch() !User {
	if cached := this.get_cached() {
		return cached
	}
	return this.fetch_force()
}

// fetch_force fetches /users/@me from Discord and updates the cache.
pub fn (mut this UserClientCurrent) fetch_force() !User {
	res := this.users.bc.raw_request(.get, '${this.users.endpoint}/@me', http.FetchConfig{})!
	user := decode_response[User](res)!
	this.set_cached(user)
	this.users.upsert(user)
	return user
}

// fetch_connections lists the authenticated user's linked connections using a user OAuth2 token.
pub fn (mut this UserClientCurrent) fetch_connections() ![]Connection {
	if !this.users.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	mut header := http.new_header()
	header.add(.authorization, this.users.bc.token)
	res := this.users.bc.raw_request(.get, '${this.users.endpoint}/@me/connections', http.FetchConfig{ header: header })!
	return decode_response_list[Connection](res)
}

// edit updates the authenticated user's profile using a user OAuth2 token.
pub fn (mut this UserClientCurrent) edit(data EditUserMeParams) !User {
	if !this.users.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	mut header := http.new_header()
	header.add(.authorization, this.users.bc.token)
	res := this.users.bc.raw_request(.patch, '${this.users.endpoint}/@me', http.FetchConfig{
		header: header
		data:   json2.encode(data)
	})!
	user := decode_response[User](res)!
	this.set_cached(user)
	this.users.upsert(user)
	return user
}

// fetch_application_role_connection retrieves the current user's role connection
// for an application. This endpoint requires a user OAuth2 token, not a bot token.
pub fn (this &UserClientCurrent) fetch_application_role_connection(application_id string) !ApplicationRoleConnection {
	if !this.users.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	mut header := http.new_header()
	header.add(.authorization, this.users.bc.token)
	res := this.users.bc.raw_request(.get, '${this.users.endpoint}/@me/applications/${application_id}/role-connection', http.FetchConfig{ header: header })!
	return decode_response[ApplicationRoleConnection](res)
}

// set_application_role_connection sets the current user's role connection for
// an application. This endpoint requires a user OAuth2 token, not a bot token.
pub fn (this &UserClientCurrent) set_application_role_connection(application_id string, connection ApplicationRoleConnection) !ApplicationRoleConnection {
	if !this.users.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	mut header := http.new_header()
	header.add(.authorization, this.users.bc.token)
	res := this.users.bc.raw_request(.put, '${this.users.endpoint}/@me/applications/${application_id}/role-connection', http.FetchConfig{
		header: header
		data:   json2.encode(connection)
	})!
	return decode_response[ApplicationRoleConnection](res)
}

// fetch_identity_profile retrieves the authenticated user identity profile.
// The configured token must be a user OAuth2 access token.
pub fn (this &UserClientCurrent) fetch_identity_profile() !User {
	return this.fetch()
}
