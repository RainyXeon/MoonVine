module discord

import net.http
import json2
import libs.lru_cache
import sync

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

pub struct AvatarDecorationData {
pub:
	asset  string
	sku_id string
}

pub struct Collectibles {
pub:
	nameplate ?Nameplate
}

pub struct Nameplate {
pub:
	sku_id  string
	asset   string
	label   string
	palette string
}

pub struct UserPrimaryGuild {
pub:
	identity_guild_id ?string
	identity_enabled  ?bool
	tag               ?string
	badge             ?string
}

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

pub struct EditUserMeParams {
pub mut:
	username ?string
	avatar   ?ImageData
	banner   ?ImageData
}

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

pub fn (mut u UserClient) upsert(user User) {
	u.cache.set(user.id, user)
	if me := u.me.get_cached() {
		if me.id == user.id {
			u.me.set_cached(user)
		}
	}
}

pub fn new_user_client(bc &Client) &UserClient {
	mut users := &UserClient{
		bc: bc
		me: UserClientCurrent{}
	}
	users.me.users = users
	users.identity_profile = new_application_client_identity_profile(users)
	return users
}

pub fn (mut this UserClient) get(user_id string) ?User {
	return this.cache.get(user_id)
}

pub fn (mut this UserClient) fetch(user_id string) !User {
	if cached := this.cache.get(user_id) {
		return cached
	}
	return this.fetch_force(user_id)
}

pub fn (mut this UserClient) fetch_force(user_id string) !User {
	res := this.bc.raw_request(.get, '${this.endpoint}/${user_id}', http.FetchConfig{})!
	user := decode_response[User](res)!
	this.upsert(user)
	return user
}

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

pub fn (mut this UserClient) leave_guild(guild_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/@me/guilds/${guild_id}', http.FetchConfig{})!
	check_response(res)!
	this.bc.guilds.cache.delete(guild_id)
	this.bc.channels.delete_by_guild(guild_id)
	this.bc.guilds.delete_members_by_guild(guild_id)
}

pub struct UserClientCurrent {
pub mut:
	cache ?User
	users &UserClient = unsafe { nil }
	data  User
	mutex sync.RwMutex
}

pub fn (mut c UserClientCurrent) get_cached() ?User {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.cache
}

pub fn (mut c UserClientCurrent) set_cached(user ?User) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.cache = user
}

pub fn (mut this UserClientCurrent) fetch() !User {
	if cached := this.get_cached() {
		return cached
	}
	return this.fetch_force()
}

pub fn (mut this UserClientCurrent) fetch_force() !User {
	res := this.users.bc.raw_request(.get, '${this.users.endpoint}/@me', http.FetchConfig{})!
	user := decode_response[User](res)!
	this.set_cached(user)
	this.users.upsert(user)
	return user
}

pub fn (mut this UserClientCurrent) fetch_connections() ![]Connection {
	if !this.users.bc.user_token {
		return error('USER_OAUTH_TOKEN_REQUIRED')
	}
	mut header := http.new_header()
	header.add(.authorization, this.users.bc.token)
	res := this.users.bc.raw_request(.get, '${this.users.endpoint}/@me/connections', http.FetchConfig{ header: header })!
	return decode_response_list[Connection](res)
}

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
