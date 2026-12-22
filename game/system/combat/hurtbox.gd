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

var invulnerable: bool = false
var blocking: bool = false


func _ready() -> void:
	if owner_body == null:
		push_warning("Hurtbox '%s': owner_body is not set." % name)


func receive_hit(attack: AttackData, attacker: Node3D) -> Outcome:
	if invulnerable:
		return Outcome.IGNORED
	if blocking and is_in_front(attacker.global_position):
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
