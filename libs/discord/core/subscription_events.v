module core

// EntitlementEvent wraps an entitlement create, update, or delete gateway payload.
pub struct EntitlementEvent {
pub:
	entitlement Entitlement
}

// SubscriptionCreateEvent wraps a newly created subscription gateway payload.
pub struct SubscriptionCreateEvent {
pub:
	subscription SubscriptionEvent
}

// SubscriptionUpdateEvent wraps an updated subscription gateway payload.
pub struct SubscriptionUpdateEvent {
pub:
	subscription SubscriptionEvent
}

// SubscriptionDeleteEvent wraps a deleted subscription gateway payload.
pub struct SubscriptionDeleteEvent {
pub:
	subscription SubscriptionEvent
}

// SubscriptionEvent represents the subscription payload carried by subscription gateway events.
pub struct SubscriptionEvent {
pub:
	id                   string
	user_id              string
	sku_ids              []string
	entitlement_ids      []string
	current_period_start string
	current_period_end   string
	status               int
	canceled_at          ?string
	country              ?string
}
