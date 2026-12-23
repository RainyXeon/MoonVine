module core

@[heap]
struct EventDropCapture {
mut:
	calls []string
}

fn test_client_event_drop_by_id_event_and_all() {
	mut client := new_class_bot_client()
	mut cap := &EventDropCapture{}

	// Chaining still works and assigns incrementing IDs
	client.on_ready(fn [mut cap] (_ ReadyEvent) {
		cap.calls << 'ready_1'
	})
	ready_id_1 := client.last_listener_id()

	client.on_ready(fn [mut cap] (_ ReadyEvent) {
		cap.calls << 'ready_2'
	})
	ready_id_2 := client.last_listener_id()

	client.on_message_create(fn [mut cap] (_ Message) {
		cap.calls << 'msg_1'
	})
	msg_id_1 := client.last_listener_id()

	client.on_debug(fn [mut cap] (_ GatewayDebugEvent) {
		cap.calls << 'dbg_1'
	})

	assert ready_id_1 > 0
	assert ready_id_2 == ready_id_1 + 1
	assert msg_id_1 == ready_id_2 + 1
	assert client.listener_count() == 4
	assert client.event_listener_count('ready') == 2
	assert client.event_listener_count('on_ready') == 2
	assert client.event_listener_count('message_create') == 1
	assert client.event_listener_count('debug') == 1

	// Attach a gateway client and verify sync (including no duplicate on_debug)
	client.gateway = new_gateway(client, GatewayIntent.default_non_privileged())
	client.sync_gateway_events()
	assert client.gateway.listener.events.on_ready.len == 2
	assert client.gateway.listener.events.on_debug.len == 1

	// Live registration while gateway is attached syncs automatically
	client.on_debug(fn [mut cap] (_ GatewayDebugEvent) {
		cap.calls << 'dbg_2'
	})
	assert client.gateway.listener.events.on_debug.len == 2
	assert client.event_listener_count('debug') == 2

	// Drop a single listener by ID -> removed from both client and gateway.listener
	assert client.drop_listener(ready_id_1)
	assert !client.drop_listener(ready_id_1)
	assert client.event_listener_count('ready') == 1
	assert client.gateway.listener.events.on_ready.len == 1
	for handler in client.gateway.listener.events.on_ready {
		handler(ReadyEvent{})
	}
	assert cap.calls == ['ready_2']

	// Drop an entire event by name (without or with 'on_' prefix)
	assert !client.drop_event('nonexistent_event')
	assert client.drop_event('debug')
	assert client.event_listener_count('debug') == 0
	assert client.gateway.listener.events.on_debug.len == 0
	assert client.drop_event('on_message_create')
	assert client.event_listener_count('message_create') == 0
	assert client.gateway.listener.events.on_message_create.len == 0

	// Drop all remaining listeners
	client.drop_all_events()
	assert client.listener_count() == 0
	assert client.last_listener_id() == 0
	assert client.gateway.listener.events.on_ready.len == 0
}
