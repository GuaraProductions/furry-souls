class_name Knockback
extends Node
## Slides a fighter away from an attack with `push_distance`, blocked or not. Fast at the
## start, then slower. A dodged hit does not push.
## The owner adds the result of `tick` to its velocity each physics frame.

#region Exports
@export var hurtbox: Hurtbox
## Seconds of the slide.
@export_range(0.05, 1.5, 0.05) var push_time: float = 0.4
#endregion

#region State
var _direction: Vector3 = Vector3.ZERO
var _distance: float = 0.0
var _elapsed: float = 0.0
#endregion


#region Lifecycle
func _ready() -> void:
	if hurtbox == null:
		push_warning("Knockback '%s': hurtbox is null." % name)
		return
	hurtbox.hit_received.connect(_on_hurtbox_hit)
	hurtbox.hit_blocked.connect(_on_hurtbox_hit)
#endregion


#region Public API
func start(direction: Vector3, distance: float) -> void:
	_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	_distance = distance
	_elapsed = 0.0


## Speed of the slide for this frame. Zero when there is no push.
func tick(delta: float) -> Vector3:
	if _distance <= 0.0 or delta <= 0.0:
		return Vector3.ZERO
	var before: float = _progress()
	_elapsed += delta
	var step: float = (_progress() - before) * _distance
	if _elapsed >= push_time:
		_distance = 0.0
	return _direction * step / delta


func stop() -> void:
	_distance = 0.0
#endregion


#region Helpers
## Part of the distance that is done, from 0 to 1 (ease out).
func _progress() -> float:
	var left: float = 1.0 - minf(_elapsed / push_time, 1.0)
	return 1.0 - left * left
#endregion


#region Signal Handlers
func _on_hurtbox_hit(attack: AttackData, attacker: Node3D) -> void:
	if attack.push_distance <= 0.0 or attacker == null:
		return
	start(hurtbox.global_position - attacker.global_position, attack.push_distance)
#endregion
