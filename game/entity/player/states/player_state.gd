class_name PlayerState
extends State
## Base of the player states. `_bind` connects a signal that `exit` removes.

@onready var player: Player = owner as Player
@onready var _model: CharacterModel = %Model
@onready var _events: AnimationEvents = _model.get_events()

var _bound_signals: Array[Signal] = []
var _bound_handlers: Array[Callable] = []


func exit() -> void:
	for index: int in _bound_signals.size():
		if _bound_signals[index].is_connected(_bound_handlers[index]):
			_bound_signals[index].disconnect(_bound_handlers[index])
	_bound_signals.clear()
	_bound_handlers.clear()


func _bind(source: Signal, handler: Callable) -> void:
	source.connect(handler)
	_bound_signals.append(source)
	_bound_handlers.append(handler)
