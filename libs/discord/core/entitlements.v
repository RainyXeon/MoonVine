module core

import net.http
import json2
import net.urllib

// SKU represents a purchasable Discord store SKU belonging to an application.
pub struct SKU {
pub:
	id             string
	type           int
	application_id string
	name           string
	slug           string
	flags          int
	available      ?bool
	release_date   ?string
	premium        ?bool
}

// Entitlement represents a user's or guild's access grant to an application SKU.
pub struct Entitlement {
pub:
	id             string
	sku_id         string
	application_id string
	user_id        ?string
	type           int
	deleted        bool
	starts_at      ?string
	ends_at        ?string
	guild_id       ?string
	consumed       ?bool
}

// EntitlementQueryParams specifies filters for listing an application's entitlements.
pub struct EntitlementQueryParams {
pub mut:
	user_id            ?string
	guild_id           ?string
	sku_ids            ?[]string
	before             ?string
	after              ?string
	limit              ?int
	guild_subscription ?bool
}

// EntitlementConsumeResponse identifies a consumed one-time purchase entitlement.
pub struct EntitlementConsumeResponse {
pub:
	id string
}

// CreateTestEntitlementParams configures creation of a test entitlement for development.
pub struct CreateTestEntitlementParams {
pub:
	sku_id     string
	owner_id   string
	owner_type int
}

// EntitlementClient provides REST methods for SKUs, entitlements, and subscriptions.
@[heap]
pub struct EntitlementClient {
pub:
	endpoint string = '/applications'
pub mut:
	bc &Client
}

// new_entitlement_client constructs an EntitlementClient attached to bc.
pub fn new_entitlement_client(bc &Client) &EntitlementClient {
	return &EntitlementClient{ bc: bc }
}

// fetch lists entitlements for application_id matching params.
pub fn (this &EntitlementClient) fetch(application_id string, params EntitlementQueryParams) ![]Entitlement {
	res := this.bc.raw_request(.get, '${this.endpoint}/${application_id}/entitlements${params.query()}', http.FetchConfig{})!
	return decode_response_list[Entitlement](res)
}

// query encodes entitlement query filters into a URL query string.
pub fn (params EntitlementQueryParams) query() string {
	mut pairs := []string{}
	if value := params.user_id { pairs << 'user_id=${urllib.query_escape(value)}' }
	if value := params.guild_id { pairs << 'guild_id=${urllib.query_escape(value)}' }
	if value := params.sku_ids {
		for id in value { pairs << 'sku_ids=${urllib.query_escape(id)}' }
	}
	if value := params.before { pairs << 'before=${urllib.query_escape(value)}' }
	if value := params.after { pairs << 'after=${urllib.query_escape(value)}' }
	if value := params.limit { pairs << 'limit=${value}' }
	if value := params.guild_subscription { pairs << 'guild_subscription=${value}' }
	return if pairs.len > 0 { '?${pairs.join('&')}' } else { '' }
}

// fetch_skus lists an application's purchasable SKUs.
pub fn (this &EntitlementClient) fetch_skus(application_id string) ![]SKU {
	res := this.bc.raw_request(.get, '${this.endpoint}/${application_id}/skus', http.FetchConfig{})!
	return decode_response_list[SKU](res)
}

// fetch_subscriptions lists subscriptions for a SKU. Bot owner / entitlement
// routes are authenticated with the application's bot token.
pub fn (this &EntitlementClient) fetch_subscriptions(application_id string, sku_id string, params SubscriptionQueryParams) ![]Subscription {
	res := this.bc.raw_request(.get, '${this.endpoint}/${application_id}/subscriptions/${sku_id}${params.query()}', http.FetchConfig{})!
	return decode_response_list[Subscription](res)
}

// consume marks a one-time purchase entitlement as consumed.
pub fn (this &EntitlementClient) consume(application_id string, entitlement_id string) ! {
	res := this.bc.raw_request(.post, '${this.endpoint}/${application_id}/entitlements/${entitlement_id}/consume', http.FetchConfig{})!
	check_response(res)!
}

// delete_test_entitlement deletes a test entitlement from application_id.
pub fn (this &EntitlementClient) delete_test_entitlement(application_id string, entitlement_id string) ! {
	res := this.bc.raw_request(.delete, '${this.endpoint}/${application_id}/entitlements/${entitlement_id}', http.FetchConfig{})!
	check_response(res)!
}

// create_test_entitlement creates a test entitlement for application_id.
pub fn (this &EntitlementClient) create_test_entitlement(application_id string, params CreateTestEntitlementParams) !Entitlement {
	res := this.bc.raw_request(.post, '${this.endpoint}/${application_id}/entitlements', http.FetchConfig{
		data: json2.encode(params)
	})!
	return decode_response[Entitlement](res)
}
