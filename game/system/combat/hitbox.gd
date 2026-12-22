class_name Hitbox
extends Area3D
## Area that deals hits. Collision layer is 0; the owner scene sets the mask.
## One hit per Hurtbox for each activation.

#region Constants & Signals
## The hitbox starts to deal `attack`.
signal activated(attack: AttackData)
## A hit touched a target, blocked or not. A dodged hit (invulnerable target) does not count.
signal hit_landed(attack: AttackData, blocked: bool)

## Meters from the origin to the part of the blade that gives the strike its direction.
const STRIKE_OFFSET: float = 0.3
#endregion

#region Exports
@export var attacker: Node3D
#endregion

#region State
var _attack: AttackData
var _active: bool = false
var _already_hit: Array[Hurtbox] = []
var _last_position: Vector3 = Vector3.ZERO
#endregion


#region Lifecycle
func _ready() -> void:
	collision_layer = 0
	monitorable = false
	monitoring = false
	set_physics_process(false)
	area_entered.connect(_on_area_entered)
	if attacker == null:
		push_warning("Hitbox '%s': attacker is not set." % name)


# Runs only while active: remembers the blade position, for the direction of the strike.
func _physics_process(_delta: float) -> void:
	_last_position = _strike_position()
#endregion


#region Public API
func activate(attack: AttackData) -> void:
	_attack = attack
	_already_hit.clear()
	_active = true
	monitoring = true
	_last_position = _strike_position()
	set_physics_process(true)
	if attack != null:
		activated.emit(attack)
	for area: Area3D in get_overlapping_areas():
		var hurtbox: Hurtbox = area as Hurtbox
		if hurtbox != null:
			try_hit(hurtbox)


func deactivate() -> void:
	_active = false
	_attack = null
	monitoring = false
	set_physics_process(false)


func is_active() -> bool:
	return _active


## Returns true if the hit was delivered.
func try_hit(hurtbox: Hurtbox) -> bool:
	if not _active or hurtbox == null:
		return false
	if attacker != null and hurtbox.owner_body == attacker:
		return false
	if _already_hit.has(hurtbox):
		return false
	_already_hit.append(hurtbox)
	var at: Vector3 = _strike_position()
	var attack: AttackData = _attack # The hit can end this activation.
	var outcome: Hurtbox.Outcome = hurtbox.receive_hit(
		attack, attacker, at.y, at - _last_position
	)
	if outcome != Hurtbox.Outcome.IGNORED:
		hit_landed.emit(attack, outcome == Hurtbox.Outcome.BLOCKED)
	return true
#endregion


#region Helpers
## A point on the outer part of the blade (the local +Z side): it moves with the swing.
func _strike_position() -> Vector3:
	return global_transform * Vector3(0.0, 0.0, STRIKE_OFFSET)
#endregion


#region Signal Handlers
func _on_area_entered(area: Area3D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox != null:
		try_hit(hurtbox)
#endregion
