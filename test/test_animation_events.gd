extends GutBaseTest

var _events: AnimationEvents


func before_each() -> void:
	_events = AnimationEvents.new()
	add_child_autofree(_events)
	watch_signals(_events)


func test_each_method_emits_its_signal() -> void:
	var pairs: Dictionary[StringName, String] = {
		AnimationEvents.METHOD_HITBOX_ON: "hitbox_enabled",
		AnimationEvents.METHOD_HITBOX_OFF: "hitbox_disabled",
		AnimationEvents.METHOD_IFRAMES_ON: "iframes_started",
		AnimationEvents.METHOD_IFRAMES_OFF: "iframes_ended",
		AnimationEvents.METHOD_HEAL_POINT: "heal_reached",
		AnimationEvents.METHOD_ACTION_END: "action_ended",
		AnimationEvents.METHOD_AOE_ON: "aoe_enabled",
		AnimationEvents.METHOD_AOE_OFF: "aoe_disabled",
		AnimationEvents.METHOD_TAKEOFF: "took_off",
	}
	for method: StringName in pairs:
		_events.call(method)
		assert_signal_emitted(_events, pairs[method])
