module core

import x.json2
import net.http

// InteractionData holds the command, component, or modal payload of an interaction.
pub struct InteractionData {
pub:
	id             ?string
	name           ?string
	command_type   ?int @[json: 'type']
	resolved       ?ResolvedData
	options        ?[]InteractionDataOption
	guild_id       ?string
	target_id      ?string
	custom_id      ?string
	component_type ?int
	values         ?[]string
	components     ?[]MessageComponent
}

// ApplicationCommandType enumerates Discord application command types.
pub enum ApplicationCommandType {
	chat_input          = 1
	user                = 2
	message             = 3
	primary_entry_point = 4
}

// ApplicationCommandOptionType enumerates Discord command option value types.
pub enum ApplicationCommandOptionType {
	sub_command       = 1
	sub_command_group = 2
	string            = 3
	integer           = 4
	boolean           = 5
	user              = 6
	channel           = 7
	role              = 8
	mentionable       = 9
	number            = 10
	attachment        = 11
}

// ApplicationIntegrationType enumerates where an application can be installed.
pub enum ApplicationIntegrationType {
	guild_install = 0
	user_install  = 1
}

// InteractionContextType enumerates contexts where an interaction can be triggered.
pub enum InteractionContextType {
	guild           = 0
	bot_dm          = 1
	private_channel = 2
}

// InteractionDataOption represents a single argument or nested subcommand option in an interaction.
pub struct InteractionDataOption {
pub:
	name        string
	option_type int @[json: 'type']
	value       ?json2.Any
	options     ?[]InteractionDataOption
	focused     ?bool
}

// InteractionResponse defines the callback payload sent to acknowledge or answer an interaction.
pub struct InteractionResponse {
pub mut:
	response_type int @[json: 'type']
	data          ?CreateMessageParams
}

// ApplicationCommandCreateParams configures creation or overwrite of an application command.
pub struct ApplicationCommandCreateParams {
pub mut:
	name                       string
	name_localizations         ?map[string]string
	description                ?string
	description_localizations  ?map[string]string
	options                    ?[]ApplicationCommandOption
	default_member_permissions ?string
	dm_permission              ?bool
	default_permission         ?bool
	command_type               ?int @[json: 'type']
	nsfw                       ?bool
	integration_types          ?[]int
	contexts                   ?[]int
}

// ApplicationCommandEditParams configures updates to an existing application command.
pub struct ApplicationCommandEditParams {
pub mut:
	name                       ?string
	name_localizations         ?map[string]string
	description                ?string
	description_localizations  ?map[string]string
	options                    ?[]ApplicationCommandOption
	default_member_permissions ?string
	dm_permission              ?bool
	default_permission         ?bool
	nsfw                       ?bool
	integration_types          ?[]int
	contexts                   ?[]int
}

// InteractionClient provides REST methods for interaction responses, follow-ups, and application commands.
@[heap]
pub struct InteractionClient {
pub:
	endpoint string = '/interactions'
pub mut:
	bc &Client
}

// new_interaction_client constructs an InteractionClient attached to bc.
pub fn new_interaction_client(bc &Client) &InteractionClient {
	return &InteractionClient{
		bc: bc
	}
}

// create_response posts an initial callback response to an interaction.
pub fn (this &InteractionClient) create_response(interaction_id string, interaction_token string, response InteractionResponse) ! {
	res := this.bc.raw_request(.post, '${this.endpoint}/${interaction_id}/${interaction_token}/callback', http.FetchConfig{
		data: json2.encode(response)
	})!
	check_response(res)!
}

// fetch_original_response retrieves the original response message for an interaction.
pub fn (this &InteractionClient) fetch_original_response(application_id string, interaction_token string) !Message {
	res := this.bc.raw_request(.get, '/webhooks/${application_id}/${interaction_token}/messages/@original', http.FetchConfig{})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// edit_original_response edits the original response message for an interaction.
pub fn (this &InteractionClient) edit_original_response(application_id string, interaction_token string, params EditMessageParams) !Message {
	res := this.bc.raw_request(.patch, '/webhooks/${application_id}/${interaction_token}/messages/@original', http.FetchConfig{
		data: json2.encode(params)
	})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// delete_original_response deletes the original response message for an interaction.
pub fn (this &InteractionClient) delete_original_response(application_id string, interaction_token string) ! {
	res := this.bc.raw_request(.delete, '/webhooks/${application_id}/${interaction_token}/messages/@original', http.FetchConfig{})!
	check_response(res)!
}

// create_followup sends a follow-up message for an interaction.
pub fn (this &InteractionClient) create_followup(application_id string, interaction_token string, params CreateMessageParams) !Message {
	res := this.bc.raw_request(.post, '/webhooks/${application_id}/${interaction_token}', http.FetchConfig{
		data: json2.encode(params)
	})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// fetch_followup retrieves a follow-up message by ID.
pub fn (this &InteractionClient) fetch_followup(application_id string, interaction_token string, message_id string) !Message {
	res := this.bc.raw_request(.get, '/webhooks/${application_id}/${interaction_token}/messages/${message_id}', http.FetchConfig{})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// edit_followup edits an existing follow-up message by ID.
pub fn (this &InteractionClient) edit_followup(application_id string, interaction_token string, message_id string, params EditMessageParams) !Message {
	res := this.bc.raw_request(.patch, '/webhooks/${application_id}/${interaction_token}/messages/${message_id}', http.FetchConfig{
		data: json2.encode(params)
	})!
	mut msg := decode_response[Message](res)!
	msg.client = this.bc
	return msg
}

// delete_followup deletes a follow-up message by ID.
pub fn (this &InteractionClient) delete_followup(application_id string, interaction_token string, message_id string) ! {
	res := this.bc.raw_request(.delete, '/webhooks/${application_id}/${interaction_token}/messages/${message_id}', http.FetchConfig{})!
	check_response(res)!
}

// fetch_global_commands lists all global commands registered for application_id.
pub fn (this &InteractionClient) fetch_global_commands(application_id string) ![]ApplicationCommand {
	res := this.bc.raw_request(.get, '/applications/${application_id}/commands', http.FetchConfig{})!
	return decode_response_list[ApplicationCommand](res)
}

// create_global_command registers or updates a global command for application_id.
pub fn (this &InteractionClient) create_global_command(application_id string, params ApplicationCommandCreateParams) !ApplicationCommand {
	res := this.bc.raw_request(.post, '/applications/${application_id}/commands', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[ApplicationCommand](res)
}

// bulk_overwrite_global_commands replaces all global commands for application_id.
pub fn (this &InteractionClient) bulk_overwrite_global_commands(application_id string, commands []ApplicationCommandCreateParams) ![]ApplicationCommand {
	res := this.bc.raw_request(.put, '/applications/${application_id}/commands', http.FetchConfig{
		data: json2.encode(commands)
	})!
	return decode_response_list[ApplicationCommand](res)
}

// delete_global_command deletes a global command by ID.
pub fn (this &InteractionClient) delete_global_command(application_id string, command_id string) ! {
	res := this.bc.raw_request(.delete, '/applications/${application_id}/commands/${command_id}', http.FetchConfig{})!
	check_response(res)!
}

// fetch_guild_commands lists all guild-scoped commands registered in guild_id.
pub fn (this &InteractionClient) fetch_guild_commands(application_id string, guild_id string) ![]ApplicationCommand {
	res := this.bc.raw_request(.get, '/applications/${application_id}/guilds/${guild_id}/commands', http.FetchConfig{})!
	return decode_response_list[ApplicationCommand](res)
}

// create_guild_command registers or updates a guild-scoped command in guild_id.
pub fn (this &InteractionClient) create_guild_command(application_id string, guild_id string, params ApplicationCommandCreateParams) !ApplicationCommand {
	res := this.bc.raw_request(.post, '/applications/${application_id}/guilds/${guild_id}/commands', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[ApplicationCommand](res)
}

// bulk_overwrite_guild_commands replaces all guild-scoped commands in guild_id.
pub fn (this &InteractionClient) bulk_overwrite_guild_commands(application_id string, guild_id string, commands []ApplicationCommandCreateParams) ![]ApplicationCommand {
	res := this.bc.raw_request(.put, '/applications/${application_id}/guilds/${guild_id}/commands', http.FetchConfig{
		data: json2.encode(commands)
	})!
	return decode_response_list[ApplicationCommand](res)
}

// delete_guild_command deletes a guild-scoped command by ID from guild_id.
pub fn (this &InteractionClient) delete_guild_command(application_id string, guild_id string, command_id string) ! {
	res := this.bc.raw_request(.delete, '/applications/${application_id}/guilds/${guild_id}/commands/${command_id}', http.FetchConfig{})!
	check_response(res)!
}
