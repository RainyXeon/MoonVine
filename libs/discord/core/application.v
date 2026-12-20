module core

import net.http
import json2
import sync

// Application represents a Discord application returned by the API.
pub struct Application {
pub:
	bot_public                        bool
	bot_require_code_grant            bool
	cover_image                       ?string
	description                       string
	flags                             int
	flags_new                         string
	guild_id                          ?string
	icon                              ?string
	id                                string
	integration_types_config          map[string]IntegrationTypeConfig
	name                              string
	interactions_endpoint_url         ?string
	role_connections_verification_url ?string
	event_webhooks_url                ?string
	event_webhooks_status             int
	owner                             ?ApplicationUser
	primary_sku_id                    ?string
	slug                              ?string
	team                              ?Team
	verify_key                        string
}

// IntegrationTypeConfig holds OAuth2 installation configuration for an integration type.
pub struct IntegrationTypeConfig {
pub:
	oauth2_install_params ?OAuth2InstallParams
}

// OAuth2InstallParams defines default OAuth2 scopes and permissions for installing an application.
pub struct OAuth2InstallParams {
pub:
	scopes      []string
	permissions string
}

// ApplicationUser represents an application owner or team member user summary.
pub struct ApplicationUser {
pub:
	avatar        ?string
	discriminator string
	flags         ?int // Optional because it's present in `owner`, but omitted in `team.members[].user`
	id            string
	username      string
}

// Team represents a Discord developer team that owns an application.
pub struct Team {
pub:
	name          string
	icon          ?string
	id            string
	owner_user_id string
	members       []TeamMember
}

// TeamMember represents a member belonging to a Discord developer team.
pub struct TeamMember {
pub:
	membership_state int
	permissions      []string
	team_id          string
	user             User
}

// ActivityInstance describes an active Embedded App SDK activity instance.
pub struct ActivityInstance {
pub:
	application_id string
	instance_id    string
	launch_id      string
	location       ActivityLocation
	users          []string
}

// ActivityLocation identifies where an activity instance is running.
pub struct ActivityLocation {
pub:
	id         string
	kind       string
	channel_id string
	guild_id   ?string // Optional because guild_id is omitted when kind is "pc" (private/DM channel)
}

// EditCurrentApplicationParams configures updates to the authenticated application.
pub struct EditCurrentApplicationParams {
pub mut:
	custom_install_url                ?string
	description                       ?string
	role_connections_verification_url ?string
	install_params                    ?InstallParams
	integration_types_config          ?map[string]IntegrationTypeConfig
	flags                             ?int
	icon                              ?string // Data URI scheme (e.g. data:image/png;base64,...)
	cover_image                       ?string // Data URI scheme
	interactions_endpoint_url         ?string
	tags                              ?[]string // Max 5 tags, max 20 characters each
	event_webhooks_url                ?string
	event_webhooks_status             ?int
	event_webhooks_types              ?[]string
}

// InstallParams specifies default OAuth2 scopes and permissions for an application install link.
pub struct InstallParams {
pub mut:
	scopes      []string
	permissions string
}

// ApplicationCommand represents a registered global or guild application command.
pub struct ApplicationCommand {
pub:
	id                         string
	command_type               ?int @[json: 'type']
	application_id             string
	guild_id                   ?string
	name                       string
	name_localizations         ?map[string]string
	description                string
	description_localizations  ?map[string]string
	options                    ?[]ApplicationCommandOption
	default_member_permissions ?string
	dm_permission              ?bool
	default_permission         ?bool
	nsfw                       ?bool
	integration_types          ?[]int
	contexts                   ?[]int
	version                    string
	handler                    ?int
}

// ApplicationCommandOption defines a parameter, subcommand, or subcommand group on a command.
pub struct ApplicationCommandOption {
pub:
	option_type               int @[json: 'type']
	name                      string
	name_localizations        ?map[string]string
	description               string
	description_localizations ?map[string]string
	required                  ?bool
	choices                   ?[]ApplicationCommandOptionChoice
	channel_types             ?[]int
	min_value                 ?f64
	max_value                 ?f64
	min_length                ?int
	max_length                ?int
	autocomplete              ?bool
pub mut:
	options ?[]ApplicationCommandOption
}

// ApplicationCommandOptionChoice defines a selectable choice for a command option.
pub struct ApplicationCommandOptionChoice {
pub:
	name               string
	name_localizations ?map[string]string
	value              string // Can be string, int, or double in Discord JSON
}

// ApplicationRoleConnection represents a user's linked role connection for an application.
pub struct ApplicationRoleConnection {
pub:
	platform_name     ?string
	platform_username ?string
	metadata          map[string]json2.Any
}

// ApplicationRoleConnectionMetadata defines a linked role metadata record for an application.
pub struct ApplicationRoleConnectionMetadata {
pub:
	id                        string
	type                      int @[json: 'type']
	key                       string
	name                      string
	description               string
	name_localizations        ?map[string]string
	description_localizations ?map[string]string
}

// ApplicationRoleConnectionMetadataType is the Discord metadata value type.
pub enum ApplicationRoleConnectionMetadataType {
	integer  = 1
	boolean  = 2
	datetime = 3
	number   = 4
}

// EditApplicationRoleConnectionMetadata configures a linked role metadata definition update.
pub struct EditApplicationRoleConnectionMetadata {
pub mut:
	type                      int @[json: 'type']
	key                       string
	name                      string
	description               string
	name_localizations        ?map[string]string
	description_localizations ?map[string]string
}

// ApplicationClient manages the application cache and REST endpoints under /applications.
@[heap]
pub struct ApplicationClient {
pub:
	endpoint string = '/applications'
pub mut:
	cache ?Application
	mutex sync.RwMutex
	bc    &Client
}

// get_cached returns the cached Application payload in a thread-safe manner.
pub fn (mut c ApplicationClient) get_cached() ?Application {
	c.mutex.rlock()
	defer {
		c.mutex.runlock()
	}
	return c.cache
}

// set_cached updates the cached Application payload in a thread-safe manner.
pub fn (mut c ApplicationClient) set_cached(app ?Application) {
	c.mutex.@lock()
	defer {
		c.mutex.unlock()
	}
	c.cache = app
}

// new_application_client constructs an ApplicationClient attached to bc.
pub fn new_application_client(bc &Client) &ApplicationClient {
	mut app := &ApplicationClient{ bc: bc }
	return app
}

// fetch retrieves the current application from /applications/@me and updates the cache.
pub fn (mut this ApplicationClient) fetch() !Application {
	res := this.bc.raw_request(.get, '${this.endpoint}/@me', http.FetchConfig{}) or {
		return err
	}

	json_data := decode_response[Application](res)!

	this.set_cached(json_data)

	return json_data
}

// edit updates the current application via /applications/@me and updates the cache.
pub fn (mut this ApplicationClient) edit(data EditCurrentApplicationParams) !Application {
	res := this.bc.raw_request(.patch, '${this.endpoint}/@me', http.FetchConfig{ data: json2.encode(data) }) or {
		return err
	}

	json_data := decode_response[Application](res)!

	this.set_cached(json_data)

	return json_data
}

// fetch_activity_instance retrieves an active activity instance by ID for the current application.
pub fn (mut this ApplicationClient) fetch_activity_instance(instance_id string) !ActivityInstance {
	mut application_data := this.get_cached()

	if application_data == none {
		application_data = this.fetch() or {
			return err
		}
	}

	res := this.bc.raw_request(.get, '${this.endpoint}/${application_data?.id}/activity-instances/${instance_id}', http.FetchConfig{}) or {
		return err
	}

	json_data := decode_response[ActivityInstance](res)!

	return json_data
}

// fetch_role_connection_metadata retrieves an application's role connection
// metadata definitions.
pub fn (this &ApplicationClient) fetch_role_connection_metadata(application_id string) ![]ApplicationRoleConnectionMetadata {
	res := this.bc.raw_request(.get, '${this.endpoint}/${application_id}/role-connections/metadata', http.FetchConfig{})!
	return decode_response_list[ApplicationRoleConnectionMetadata](res)
}

// edit_role_connection_metadata updates an application's metadata definitions.
pub fn (this &ApplicationClient) edit_role_connection_metadata(application_id string, metadata []EditApplicationRoleConnectionMetadata) ![]ApplicationRoleConnectionMetadata {
	res := this.bc.raw_request(.put, '${this.endpoint}/${application_id}/role-connections/metadata', http.FetchConfig{
		data: json2.encode(metadata)
	})!
	return decode_response_list[ApplicationRoleConnectionMetadata](res)
}

// fetch_user_role_connection is the endpoint alias on the application
// resource for application-centric SDK usage.
pub fn (this &ApplicationClient) fetch_user_role_connection() !ApplicationRoleConnection {
	mut user_me := this.bc.users.me
	application := this.fetch()!
	return user_me.fetch_application_role_connection(application.id)
}

// ApplicationClientIdentityProfile exposes current-user identity and role connection helpers.
pub struct ApplicationClientIdentityProfile {
pub mut:
	users &UserClient
}

// new_application_client_identity_profile constructs an identity profile helper backed by users.
pub fn new_application_client_identity_profile(users &UserClient) &ApplicationClientIdentityProfile {
	return &ApplicationClientIdentityProfile{ users: users }
}

// fetch retrieves the authenticated user's identity profile.
pub fn (this &ApplicationClientIdentityProfile) fetch() !User {
	return this.users.me.fetch_identity_profile()
}

// fetch_connections lists external account connections for the authenticated user.
pub fn (this &ApplicationClientIdentityProfile) fetch_connections() ![]Connection {
	return this.users.me.fetch_connections()
}

// fetch_role_connection retrieves the authenticated user's role connection for application_id.
pub fn (this &ApplicationClientIdentityProfile) fetch_role_connection(application_id string) !ApplicationRoleConnection {
	return this.users.me.fetch_application_role_connection(application_id)
}

// set_role_connection updates the authenticated user's role connection for application_id.
pub fn (this &ApplicationClientIdentityProfile) set_role_connection(application_id string, connection ApplicationRoleConnection) !ApplicationRoleConnection {
	return this.users.me.set_application_role_connection(application_id, connection)
}
