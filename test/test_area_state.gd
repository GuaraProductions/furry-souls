extends GutBaseTest

const AREA_STATE_UID: String = "uid://cgauewpdnhvls"


func test_request_reset_emits_signal() -> void:
	var area: AreaState = AreaState.new()
	watch_signals(area)
	area.request_reset()
	assert_signal_emitted(area, "reset_requested")


func test_tres_is_shared_instance() -> void:
	var first: AreaState = load(AREA_STATE_UID) as AreaState
	var second: AreaState = load(AREA_STATE_UID) as AreaState
	assert_not_null(first)
	assert_same(first, second)
