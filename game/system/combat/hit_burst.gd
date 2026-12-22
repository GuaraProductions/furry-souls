class_name HitBurst
extends Node3D
## One particle burst at a contact point (blood, sparks). The children are equal
## GPUParticles3D emitters that point to -Z. They take turns, so a quick second hit
## does not cut the first burst, and no node is created during a fight.

var _emitters: Array[GPUParticles3D] = []
var _next: int = 0


func _ready() -> void:
	for child: Node in get_children():
		if child is GPUParticles3D:
			_emitters.append(child)
	if _emitters.is_empty():
		push_warning("HitBurst '%s': no GPUParticles3D children." % name)


## Bursts at `point` toward `direction`. `amount` is the part of the particles used (0 to 1).
func burst(point: Vector3, direction: Vector3, amount: float = 1.0) -> void:
	if _emitters.is_empty():
		return
	var emitter: GPUParticles3D = _emitters[_next]
	_next = (_next + 1) % _emitters.size()
	emitter.global_position = point
	if not direction.is_zero_approx():
		var up: Vector3 = Vector3.UP if absf(direction.normalized().y) < 0.99 else Vector3.RIGHT
		emitter.global_basis = Basis.looking_at(direction, up)
	emitter.amount_ratio = clampf(amount, 0.0, 1.0)
	emitter.restart()
