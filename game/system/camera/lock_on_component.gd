class_name LockOnComponent
extends Node
## Lock-on target selection. It has no input of its own: the owner calls
## `toggle`, `cycle` and `update`.
##
## The static functions are at the top of the file on purpose: the linter only
## sees lines that start with "func ", so a static function after a normal
## function counts as part of that function.

#region Constants & Signals
signal target_changed(target: Node3D)
#endregion

#region Exports
@export_group("Range")
@export_range(1.0, 100.0, 0.5) var max_range: float = 15.0
@export_range(1.0, 100.0, 0.5) var break_range: float = 20.0
#endregion

#region State
var target: Node3D

# A freed target compares equal to null, so `target == null` cannot tell
# "no target" from "freed target". This flag can.
var _has_target: bool = false
#endregion


#region Static Helpers
## Picks the candidate with the smallest angle to the camera forward vector.
static func choose_target(cam_pos: Vector3, cam_forward: Vector3, candidates: Array[Node3D], max_range: float) -> Node3D:
	var best: Node3D = null
	var best_dot: float = -2.0
	var forward: Vector3 = cam_forward.normalized()
	for candidate: Node3D in candidates:
		var to_candidate: Vector3 = candidate.global_position - cam_pos
		var distance: float = to_candidate.length()
		if distance > max_range or distance < 0.001:
			continue
		var dot: float = forward.dot(to_candidate / distance)
		if dot <= 0.0:
			continue
		if dot > best_dot:
			best_dot = dot
			best = candidate
	return best


## Picks the nearest candidate (by horizontal angle) on the side of `dir`
## (+1 right, -1 left). Returns `current` when there is none on that side (no wrap).
## Parameters: current, cam position, cam forward, candidates, max range, direction.
## The parameter list is fixed by docs/m1/CONTRATOS.md.
static func next_target(current: Node3D, pos: Vector3, fwd: Vector3, nodes: Array[Node3D], dist: float, dir: int) -> Node3D:
	var forward: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
	var right: Vector3 = forward.cross(Vector3.UP)
	var current_angle: float = 0.0
	if is_instance_valid(current):
		current_angle = _signed_angle(current.global_position - pos, forward, right)
	var best: Node3D = current
	var best_delta: float = INF
	for candidate: Node3D in nodes:
		if candidate == current:
			continue
		var to_candidate: Vector3 = candidate.global_position - pos
		if to_candidate.length() > dist:
			continue
		var angle: float = _signed_angle(to_candidate, forward, right)
		var delta: float = (angle - current_angle) * float(signi(dir))
		if delta <= 0.0001:
			continue
		if delta < best_delta:
			best_delta = delta
			best = candidate
	return best


static func _signed_angle(to_point: Vector3, forward: Vector3, right: Vector3) -> float:
	return atan2(to_point.dot(right), to_point.dot(forward))
#endregion


#region Public API
## Locks the best target in front of the camera, or releases the current one.
func toggle(cam_pos: Vector3, cam_forward: Vector3) -> void:
	if _has_target:
		_set_target(null)
		return
	_set_target(choose_target(cam_pos, cam_forward, _get_candidates(), max_range))


## Moves the lock to the next target on one side. `direction`: +1 right, -1 left.
func cycle(direction: int, cam_pos: Vector3, cam_forward: Vector3) -> void:
	if not _has_target or not is_instance_valid(target):
		return
	_set_target(next_target(target, cam_pos, cam_forward, _get_candidates(), max_range, direction))


## Releases the target when it is freed, left the group, or is too far.
func update(owner_pos: Vector3) -> void:
	if not _has_target:
		return
	if not _is_target_usable(owner_pos):
		_set_target(null)
#endregion


#region Helpers
func _is_target_usable(owner_pos: Vector3) -> bool:
	if not is_instance_valid(target):
		return false
	if not target.is_in_group(Groups.LOCKABLE):
		return false
	return owner_pos.distance_to(target.global_position) <= break_range


func _get_candidates() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.LOCKABLE):
		var node_3d: Node3D = node as Node3D
		if node_3d != null:
			result.append(node_3d)
	return result


func _set_target(new_target: Node3D) -> void:
	var has_new: bool = is_instance_valid(new_target)
	if not has_new and not _has_target:
		return
	if has_new and _has_target and new_target == target:
		return
	target = new_target if has_new else null
	_has_target = has_new
	target_changed.emit(target)
#endregion
