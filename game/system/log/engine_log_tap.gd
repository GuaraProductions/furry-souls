class_name EngineLogTap
extends Logger
## Collects engine warnings and errors from any thread.
##
## Godot calls the logger from any thread, so every access holds the mutex.
## Nothing here prints: a print inside the logger would recurse.

const KEY_WARNING: String = "warning"
const KEY_TEXT: String = "text"

var on_pending: Callable = Callable()

var _mutex: Mutex = Mutex.new()
var _pending: Array[Dictionary] = []


func _log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace],
) -> void:
	var message: String = rationale if not rationale.is_empty() else code
	var text: String = "%s (%s:%d in %s)" % [message, file, line, function]
	var item: Dictionary = {KEY_WARNING: error_type == Logger.ERROR_TYPE_WARNING, KEY_TEXT: text}
	_mutex.lock()
	var was_empty: bool = _pending.is_empty()
	_pending.append(item)
	_mutex.unlock()
	if was_empty and on_pending.is_valid():
		on_pending.call_deferred()


func take_pending() -> Array[Dictionary]:
	_mutex.lock()
	var items: Array[Dictionary] = _pending
	_pending = []
	_mutex.unlock()
	return items
