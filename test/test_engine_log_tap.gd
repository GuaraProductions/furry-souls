extends GutBaseTest


func _log(tap: EngineLogTap, type: int, text: String) -> void:
	var traces: Array[ScriptBacktrace] = []
	tap._log_error("fn", "res://a.gd", 7, "code", text, false, type, traces)


func test_take_pending_returns_and_empties() -> void:
	var tap: EngineLogTap = EngineLogTap.new()
	_log(tap, Logger.ERROR_TYPE_WARNING, "w")
	_log(tap, Logger.ERROR_TYPE_ERROR, "e")
	var items: Array[Dictionary] = tap.take_pending()
	assert_eq(items.size(), 2)
	assert_true(items[0]["warning"])
	assert_false(items[1]["warning"])
	assert_string_contains(items[1]["text"], "res://a.gd:7")
	assert_eq(tap.take_pending().size(), 0)


func test_on_pending_called_when_queue_leaves_empty() -> void:
	var tap: EngineLogTap = EngineLogTap.new()
	var calls: Array[int] = [0]
	tap.on_pending = func() -> void: calls[0] += 1
	_log(tap, Logger.ERROR_TYPE_ERROR, "a")
	_log(tap, Logger.ERROR_TYPE_ERROR, "b")
	await wait_frames(2)
	assert_eq(calls[0], 1)
