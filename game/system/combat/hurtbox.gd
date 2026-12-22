class_name Hurtbox
extends Area3D
## Area that receives hits. Decides between a received hit and a blocked hit.
## The front of the Hurtbox is its global -Z axis.

enum Outcome { IGNORED, RECEIVED, BLOCKED }

signal hit_received(attack: AttackData, attacker: Node3D)
signal hit_blocked(attack: AttackData, attacker: Node3D)

@export var owner_body: Node3D

@export_group("Block")
@export_range(0.0, 180.0, 1.0) var block_half_angle_deg: float = 60.0

@export_group("Contact")
## Distance from the center of the body to its surface, in meters. The hit effects start there.
@export_range(0.0, 2.0, 0.05) var contact_radius: float = 0.35
## Lowest (x) and highest (y) contact point above the origin, in meters.
@export var contact_heights: Vector2 = Vector2(0.6, 1.5)

## World point where the last hit touched the body.
var contact_point: Vector3 = Vector3.ZERO
## Where the last strike pushes: away from the attacker, bent by the movement of the blade.
var contact_direction: Vector3 = Vector3.FORWARD
var invulnerable: bool = false
var blocking: bool = false


func _ready() -> void:
	if owner_body == null:
		push_warning("Hurtbox '%s': owner_body is not set." % name)


## `strike_height` is the world height of the blade. `sweep` is its movement in the last frame.
func receive_hit(
	attack: AttackData, attacker: Node3D, strike_height: float = INF, sweep: Vector3 = Vector3.ZERO
) -> Outcome:
	if invulnerable:
		return Outcome.IGNORED
	_locate_contact(attacker, strike_height, sweep)
	if blocking and not attack.grabs and is_in_front(attacker.global_position):
		hit_blocked.emit(attack, attacker)
		return Outcome.BLOCKED
	hit_received.emit(attack, attacker)
	return Outcome.RECEIVED


## True if the point is inside the block cone. Uses the horizontal angle only.
func is_in_front(point: Vector3) -> bool:
	var to_point: Vector3 = point - global_position
	to_point.y = 0.0
	if to_point.is_zero_approx():
		return true
	var front: Vector3 = -global_transform.basis.z
	front.y = 0.0
	if front.is_zero_approx():
		return false
	var angle: float = front.normalized().angle_to(to_point.normalized())
	return rad_to_deg(angle) <= block_half_angle_deg


func _locate_contact(attacker: Node3D, strike_height: float, sweep: Vector3) -> void:
	var away: Vector3 = global_position - attacker.global_position if attacker != null else Vector3.ZERO
	away.y = 0.0
	away = away.normalized()
	var height: float = clampf(
		strike_height, global_position.y + contact_heights.x, global_position.y + contact_heights.y
	)
	contact_point = global_position - away * contact_radius
	contact_point.y = height
	contact_direction = (away + sweep.normalized()).normalized()
