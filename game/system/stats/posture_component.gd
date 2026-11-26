class_name PostureComponent
extends Node
## Posture rules. Hits add posture. At max posture it breaks.
## The owner calls `tick()` each physics frame. This node does not process by itself.

## Emitted once each time the posture reaches max_posture.
signal broken

@export var moveset: BossMoveset

var posture: float = 0.0

var _time_since_add: float = 0.0


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if moveset == null:
		push_warning("PostureComponent: moveset is null.")


func add(amount: float) -> void:
	if moveset == null:
		return
	_time_since_add = 0.0
	posture += amount
	if posture >= moveset.max_posture:
		posture = 0.0
		broken.emit()


func tick(delta: float) -> void:
	if moveset == null or posture <= 0.0:
		return
	var before: float = _time_since_add
	_time_since_add += delta
	var decay_time: float = _time_since_add - maxf(before, moveset.posture_decay_delay)
	if decay_time <= 0.0:
		return
	posture = maxf(0.0, posture - moveset.posture_decay_rate * decay_time)


func reset() -> void:
	posture = 0.0
	_time_since_add = 0.0


func ratio() -> float:
	if moveset == null:
		return 0.0
	return clampf(posture / moveset.max_posture, 0.0, 1.0)
