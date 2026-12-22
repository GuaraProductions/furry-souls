extends SceneTree
## Builds the three clips of the boss grab: the reach, the throw, and the body of the player.
## Run: & $env:GODOT4_BIN --headless --path . -s res://tools/build_grab.gd
## Run it BEFORE tools/build_animations.gd, which puts the clips in the model scenes.
##
## The boss clips are recorded clips (mirrored, so that the free left hand grabs) with the left
## arm aimed on top. The player is simulated: the neck is held by the hand, and each joint has
## weight and pulls toward a struggling pose.
## The tool prints the grip and landing points. They are exports of the GrabbedState.
##
## Simulation space: the boss stands at the origin and looks at +Z.

const OUT_DIR: String = "res://game/entity/models/animations/"
const LIBRARIES: Array[String] = [
	"res://assets/quaternius/ual/UAL1_Standard.glb", "res://assets/quaternius/ual2/UAL2_Standard.glb",
]
const BODY: String = "res://assets/quaternius/ubc/base/Superhero_Male_FullBody.gltf"
const TRACK_ROOT: String = "Model/Armature/Skeleton3D:"
const BOSS_SCALE: float = 1.6
const DT: float = 1.0 / 60.0

## Times of the throw clip, in seconds after the catch.
const SLAM: float = 0.82
const BOUNCE: float = 0.34  # after the slam
const THROW_END: float = 2.3
const LIE_END: float = 1.75
## The stand-up starts before the clip ends. At the end, the player would finish both clips at once.
const STAND_UP_LEAD: float = 0.1
## Times of the reach clip.
const REACH_CATCH: float = 0.94
const REACH_OPEN: float = 0.86
const REACH_CLOSE: float = 1.04
const REACH_RECOVERY: float = 1.9
const REACH_END: float = 2.5

## Clip time (y) at each moment (x).
const REACH_MAP: Array[Vector2] = [
	Vector2(0, 0.12), Vector2(0.70, 0.50), Vector2(REACH_CATCH, 0.68), Vector2(1.25, 0.80), Vector2(REACH_END, 1.79),
]
const CATCH_MAP: Array[Vector2] = [Vector2(0, 0.68), Vector2(0.31, 0.80)]
const THROW_MAP: Array[Vector2] = [
	Vector2(-0.02, 0.0), Vector2(0.36, 0.12), Vector2(0.66, 0.25), Vector2(SLAM, 0.46), Vector2(1.16, 0.62), Vector2(2.11, 1.31),
]
## Direction of the left arm during the throw: catch, lift, cock back, slam.
const AIM_TIMES: Array[float] = [0.0, 0.06, 0.18, 0.38, 0.50, 0.68, SLAM]
const AIM_DIRECTIONS: Array[Vector3] = [
	Vector3(0, -0.05, 1), Vector3(0, 0, 1), Vector3(0, 0.1, 1), Vector3(0.1, 0.85, 0.75),
	Vector3(0.2, 0.68, 0.8), Vector3(0.35, 1.15, 0.45), Vector3(0, -0.8, 0.9),
]
const REACH_AIM: Vector3 = Vector3(0, -0.05, 1)
## Turn of the body in degrees.
const REACH_YAW: Array[Vector2] = [Vector2(0, 0), Vector2(0.68, 14), Vector2(REACH_CATCH, -6), Vector2(1.5, 0)]
const THROW_YAW: Array[Vector2] = [
	Vector2(0, -6), Vector2(0.26, 0), Vector2(0.66, 38), Vector2(SLAM, -10), Vector2(1.06, -6), Vector2(1.96, 0),
]

const ARMS: Array[String] = [
	"clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r",
]
## Joint -> parent joint of the simulated body. The neck is the fixed end.
const JOINTS: Dictionary[String, String] = {
	"spine_02": "neck_01", "pelvis": "spine_02", "calf_l": "pelvis", "foot_l": "calf_l",
	"calf_r": "pelvis", "foot_r": "calf_r", "lowerarm_l": "neck_01", "hand_l": "lowerarm_l",
	"lowerarm_r": "neck_01", "hand_r": "lowerarm_r", "Head": "neck_01",
}
## Pull of each joint toward the struggling pose, for each frame.
const PULL: Dictionary[String, float] = {
	"spine_02": 0.10, "pelvis": 0.035, "calf_l": 0.07, "calf_r": 0.07, "foot_l": 0.04, "foot_r": 0.04,
	"lowerarm_l": 0.07, "lowerarm_r": 0.07, "hand_l": 0.045, "hand_r": 0.045, "Head": 0.12,
}
## Two joints and the shortest distance between them: the body does not fold into a ball.
const LIMITS: Array[Array] = [
	["neck_01", "pelvis", 0.46], ["spine_02", "calf_l", 0.42], ["spine_02", "calf_r", 0.42],
	["pelvis", "foot_l", 0.50], ["pelvis", "foot_r", 0.50], ["neck_01", "hand_l", 0.25], ["neck_01", "hand_r", 0.25],
]
const FALL_ACCELERATION: float = 13.0
const FLOOR_HEIGHT: float = 0.08

# Clip name -> [AnimationPlayer, Skeleton3D, full clip name].
var _source: Dictionary[String, Array] = {}
var _boss: Node3D
var _boss_skeleton: Skeleton3D
var _player: Node3D
var _player_skeleton: Skeleton3D
var _now: Dictionary[String, Vector3] = {}
var _before: Dictionary[String, Vector3] = {}
var _lengths: Dictionary[String, float] = {}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_load_sources()
	_boss = _make_body(BOSS_SCALE)
	_boss_skeleton = _boss.find_children("*", "Skeleton3D", true, false)[0]
	_player = _make_body(1.0)
	_player_skeleton = _player.find_children("*", "Skeleton3D", true, false)[0]
	await process_frame
	var ok: bool = _build_reach()
	ok = _build_throw() and ok
	quit(0 if ok else 1)


# ----------------------------------------------------------------- clips

func _build_reach() -> bool:
	var clip: Animation = _new_clip(REACH_END)
	for frame: int in int(REACH_END / DT) + 1:
		var t: float = frame * DT
		var pose: Dictionary = _mix(_pose("Sword_Idle", t), _pose("Zombie_Scratch", _map(REACH_MAP, t), true), smoothstep(0.0, 0.35, t))
		pose = _mix(pose, _pose("Sword_Idle", t), smoothstep(REACH_RECOVERY, REACH_END, t))
		_apply(_boss_skeleton, pose)
		_boss.rotation.y = PI + deg_to_rad(_curve(REACH_YAW, t))
		_aim(REACH_AIM, smoothstep(REACH_OPEN - 0.06, REACH_CATCH, t) * (1.0 - smoothstep(REACH_CLOSE, REACH_CLOSE + 0.3, t)))
		_record(clip, _boss, _boss_skeleton, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), t)
	return _finish(clip, AnimNames.BOSS_GRAB, [
		[AnimationEvents.METHOD_WARNING, 0.05], [AnimationEvents.METHOD_HITBOX_ON, REACH_OPEN],
		[AnimationEvents.METHOD_HITBOX_OFF, REACH_CLOSE], [AnimationEvents.METHOD_RECOVERY_START, REACH_RECOVERY],
		[AnimationEvents.METHOD_ACTION_END, REACH_END - 0.01],
	])


func _build_throw() -> bool:
	var throw_clip: Animation = _new_clip(THROW_END)
	var body_clip: Animation = _new_clip(LIE_END)
	_pose_boss(0.0)
	var grip: Vector3 = Vector3(0, 0, _bone(_boss_skeleton, "hand_l").z + 0.12)
	# The first run finds the landing point. The second one records.
	var landing: Vector3 = _simulate(grip, grip, null, null)
	_simulate(grip, landing, throw_clip, body_clip)
	print("grab: grip_point = Vector3(%.2f, 0, %.2f)  landing_point = Vector3(%.2f, 0, %.2f)  throw_time = %.2f" % [
			-grip.x, -grip.z, -landing.x, -landing.z, SLAM])
	var ok: bool = _finish(throw_clip, AnimNames.BOSS_GRAB_THROW, [
		[AnimationEvents.METHOD_WHOOSH, 0.64], [AnimationEvents.METHOD_AOE_ON, SLAM],
		[AnimationEvents.METHOD_AOE_OFF, SLAM + 0.15], [AnimationEvents.METHOD_RECOVERY_START, SLAM + 0.6],
		[AnimationEvents.METHOD_ACTION_END, THROW_END - 0.01],
	])
	return _finish(body_clip, AnimNames.GRABBED, [
		[AnimationEvents.METHOD_BODY_FALL, SLAM + BOUNCE], [AnimationEvents.METHOD_ACTION_END, LIE_END - STAND_UP_LEAD],
	]) and ok


## Plays the throw. Records the clips when they are not null. Returns the landing point.
func _simulate(grip: Vector3, landing: Vector3, throw_clip: Animation, body_clip: Animation) -> Vector3:
	var tilt: Quaternion = Quaternion.IDENTITY
	var landed: Vector3 = grip
	for frame: int in int(THROW_END / DT) + 1:
		var t: float = frame * DT
		_pose_boss(t)
		_apply(_player_skeleton, _player_pose(t))
		if t < SLAM:
			var held: float = smoothstep(0.0, 0.12, t)
			var loose: float = held * (1.0 - smoothstep(SLAM - 0.08, SLAM, t))
			var hand: Vector3 = _bone(_boss_skeleton, "hand_l")
			var hold: Vector3 = hand + (hand - _bone(_boss_skeleton, "upperarm_l")).normalized() * 0.10
			_player.transform = Transform3D(Basis.IDENTITY, grip)
			var neck: Vector3 = _bone(_player_skeleton, "neck_01")
			if frame == 0:
				_start_body()
			_player.transform = Transform3D(Basis(tilt), Vector3.ZERO)
			_player.position = hold - _bone(_player_skeleton, "neck_01")
			_step_body(neck.lerp(hold, held))
			var down: Vector3 = (_now["pelvis"] - _now["spine_02"]).normalized()
			tilt = (Quaternion(tilt * Vector3.DOWN, down) * tilt).normalized()
			_player.transform = Transform3D(Basis(Quaternion.IDENTITY.slerp(tilt, loose)), Vector3.ZERO)
			_bend_body(loose)
			_player.position = grip.lerp(hold - _bone(_player_skeleton, "neck_01"), held)
			if t < 0.4:
				_player.position.y = maxf(_player.position.y, 0.0)
			_player.position.y *= 1.0 - smoothstep(SLAM - 0.12, SLAM, t)
			landed = Vector3(_player.position.x, 0.0, _player.position.z)
		else:
			_player.transform = Transform3D(Basis.IDENTITY, landed + Vector3.UP * _hop(t - SLAM))
		if throw_clip != null:
			_record(throw_clip, _boss, _boss_skeleton, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), t)
			# The body of the player goes from the grip point to the landing point. The clip holds the rest.
			if t <= LIE_END:
				var path: Vector3 = grip.lerp(landing, clampf(t / SLAM, 0.0, 1.0))
				_record(body_clip, _player, _player_skeleton, Transform3D(Basis.IDENTITY, path), t)
	return landed


func _pose_boss(t: float) -> void:
	var pose: Dictionary = _mix(_pose("Zombie_Scratch", _map(CATCH_MAP, t), true), _pose("OverhandThrow", _map(THROW_MAP, t), true), smoothstep(0.02, 0.28, t))
	_apply(_boss_skeleton, _mix(pose, _pose("Sword_Idle", t), smoothstep(1.71, THROW_END, t)))
	_boss.rotation.y = PI + deg_to_rad(_curve(THROW_YAW, t))
	_aim(_aim_direction(t), 1.0 - smoothstep(SLAM - 0.02, SLAM + 0.12, t))


## The pose that the player tries to reach: kicks in the air, then the fall on the back.
func _player_pose(t: float) -> Dictionary:
	var hang: Dictionary = _mix(_pose("Hit_Head", clampf(t, 0.0, 0.2)), _pose("Swim_Idle", t * 4.0), smoothstep(0.12, 0.4, t))
	hang = _mix(hang, _pose("Melee_Hook", 0.06 + 0.05 * sin(t * 17.0)), 0.75, ARMS)
	var pose: Dictionary = _mix(_pose("Idle_Shield", t), hang, smoothstep(0.0, 0.09, t))
	var after: float = t - SLAM
	return _mix(pose, _pose("Hit_Knockback", 0.30 + maxf(after, 0.0)), smoothstep(-0.1, 0.0, after))


## Height of the body after the slam: one bounce, then a small one.
func _hop(after: float) -> float:
	if after < BOUNCE:
		return 1.68 * (after / BOUNCE) * (1.0 - after / BOUNCE)
	var second: float = clampf((after - BOUNCE) / 0.18, 0.0, 1.0)
	return 0.36 * second * (1.0 - second)


# ----------------------------------------------------------------- simulated body

func _start_body() -> void:
	for joint: String in JOINTS:
		_now[joint] = _bone(_player_skeleton, joint)
		_before[joint] = _now[joint]
		_lengths[joint] = _now[joint].distance_to(_bone(_player_skeleton, JOINTS[joint]))


func _step_body(neck: Vector3) -> void:
	_now["neck_01"] = neck
	for joint: String in JOINTS:
		var place: Vector3 = _now[joint]
		var speed: Vector3 = (place - _before[joint]) * 0.985
		var pull: Vector3 = (_bone(_player_skeleton, joint) - place) * PULL[joint]
		_before[joint] = place
		_now[joint] = place + speed + Vector3.DOWN * FALL_ACCELERATION * DT * DT + pull
	for round_index: int in 12:
		for joint: String in JOINTS:
			var parent: String = JOINTS[joint]
			var bone: Vector3 = _now[joint] - _now[parent]
			var excess: Vector3 = bone * (1.0 - _lengths[joint] / maxf(bone.length(), 0.001))
			var share: float = 1.0 if parent == "neck_01" else 0.6
			_now[joint] -= excess * share
			_now[parent] += excess * (1.0 - share)
		for limit: Array in LIMITS:
			var gap: Vector3 = _now[limit[1]] - _now[limit[0]]
			var missing: float = float(limit[2]) - gap.length()
			if missing > 0.0:
				_now[limit[1]] += gap.normalized() * missing
		for joint: String in JOINTS:
			_now[joint].y = maxf(_now[joint].y, FLOOR_HEIGHT)


## Turns the bones of the player toward the simulated joints.
func _bend_body(weight: float) -> void:
	_bend("spine_02", "neck_01", _now["neck_01"] - _now["spine_02"], weight)
	_bend("neck_01", "Head", _now["Head"] - _now["neck_01"], weight * 0.7)
	# The body is at the origin here, so the start of each limb comes from the joints.
	var shift: Vector3 = _now["neck_01"] - _bone(_player_skeleton, "neck_01")
	for side: String in ["_l", "_r"]:
		_bend("thigh" + side, "calf" + side, _now["calf" + side] - shift - _bone(_player_skeleton, "thigh" + side), weight)
		_bend("calf" + side, "foot" + side, _now["foot" + side] - _now["calf" + side], weight)
		_bend("upperarm" + side, "lowerarm" + side, _now["lowerarm" + side] - shift - _bone(_player_skeleton, "upperarm" + side), weight)
		_bend("lowerarm" + side, "hand" + side, _now["hand" + side] - _now["lowerarm" + side], weight)


func _bend(bone: String, tip: String, wanted: Vector3, weight: float) -> void:
	_point(_player_skeleton, bone, tip, wanted, weight)


## Turns `bone` so that `tip` lies in the world direction `wanted`.
func _point(skeleton: Skeleton3D, bone: String, tip: String, wanted: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	var index: int = skeleton.find_bone(bone)
	var to_local: Basis = skeleton.global_basis.orthonormalized().inverse()
	var from: Vector3 = (to_local * (_bone(skeleton, tip) - _bone(skeleton, bone))).normalized()
	var turn: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(from, (to_local * wanted).normalized()), weight)
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(index)).basis
	var local: Basis = parent.inverse() * (Basis(turn) * skeleton.get_bone_global_pose(index).basis)
	skeleton.set_bone_pose_rotation(index, local.get_rotation_quaternion())
	skeleton.force_update_all_bone_transforms()


## Points the straight left arm of the boss at `direction`.
func _aim(direction: Vector3, weight: float) -> void:
	var wanted: Vector3 = _boss.global_basis.orthonormalized() * (direction * Vector3(-1, 1, -1))
	for bone: String in ["upperarm_l", "lowerarm_l"]:
		_point(_boss_skeleton, bone, "hand_l", wanted, weight)


# ----------------------------------------------------------------- poses

func _load_sources() -> void:
	for path: String in LIBRARIES:
		var library: Node3D = (load(path) as PackedScene).instantiate()
		root.add_child(library)
		var player: AnimationPlayer = library.find_children("*", "AnimationPlayer", true, false)[0]
		var skeleton: Skeleton3D = library.find_children("*", "Skeleton3D", true, false)[0]
		for clip: String in player.get_animation_list():
			_source[clip.trim_suffix("_Loop")] = [player, skeleton, clip]


## A body under a scene root, turned to -Z like in the model scenes.
func _make_body(body_scale: float) -> Node3D:
	var body: Node3D = Node3D.new()
	var model: Node3D = (load(BODY) as PackedScene).instantiate()
	model.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * body_scale), Vector3.ZERO)
	body.add_child(model)
	root.add_child(body)
	return body


## Bone name -> [position, rotation] of `clip` at `time`. `mirrored` swaps left and right.
func _pose(clip: String, time: float, mirrored: bool = false) -> Dictionary:
	var player: AnimationPlayer = _source[clip][0]
	var skeleton: Skeleton3D = _source[clip][1]
	var length: float = player.get_animation(_source[clip][2]).length
	var loops: bool = clip in ["Swim_Idle", "Idle_Shield", "Sword_Idle"]
	skeleton.reset_bone_poses()
	player.play(_source[clip][2], 0.0)
	player.seek(fposmod(time, length) if loops else clampf(time, 0.0, length - 0.01), true)
	player.pause()
	var pose: Dictionary = {}
	for bone: int in skeleton.get_bone_count():
		pose[skeleton.get_bone_name(bone)] = [skeleton.get_bone_pose_position(bone), skeleton.get_bone_pose_rotation(bone)]
	if mirrored:
		_mirror(skeleton, pose)
	return pose


func _mirror(skeleton: Skeleton3D, pose: Dictionary) -> void:
	var side: Vector3 = (skeleton.get_bone_global_rest(skeleton.find_bone("hand_l")).origin
			- skeleton.get_bone_global_rest(skeleton.find_bone("hand_r")).origin).normalized()
	var turned: Array[Quaternion] = []
	for bone: int in skeleton.get_bone_count():
		var bone_name: String = skeleton.get_bone_name(bone)
		var twin: int = bone
		if bone_name.ends_with("_l") or bone_name.ends_with("_r"):
			twin = skeleton.find_bone(bone_name.left(-1) + ("r" if bone_name.ends_with("_l") else "l"))
		var change: Quaternion = skeleton.get_bone_global_pose(twin).basis.get_rotation_quaternion() \
				* skeleton.get_bone_global_rest(twin).basis.get_rotation_quaternion().inverse()
		var axis: Vector3 = Vector3(change.x, change.y, change.z)
		axis = side * 2.0 * axis.dot(side) - axis
		turned.append(Quaternion(axis.x, axis.y, axis.z, change.w).normalized()
				* skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion())
		var parent: int = skeleton.get_bone_parent(bone)
		if parent < 0:
			continue
		pose[bone_name][1] = (turned[parent].inverse() * turned[bone]).normalized()
		if bone_name == "pelvis":
			var place: Vector3 = skeleton.get_bone_global_pose(bone).origin
			place -= side * 2.0 * place.dot(side)
			pose[bone_name][0] = turned[parent].inverse() * (place - skeleton.get_bone_global_pose(parent).origin)


func _apply(skeleton: Skeleton3D, pose: Dictionary) -> void:
	for bone_name: String in pose:
		var bone: int = skeleton.find_bone(bone_name)
		if bone >= 0:
			skeleton.set_bone_pose_position(bone, pose[bone_name][0])
			skeleton.set_bone_pose_rotation(bone, pose[bone_name][1])
	skeleton.force_update_all_bone_transforms()


## Blend of two poses. `only` limits it to some bones.
func _mix(a: Dictionary, b: Dictionary, weight: float, only: Array[String] = []) -> Dictionary:
	var out: Dictionary = {}
	for bone: String in a:
		if only.is_empty() or bone in only:
			out[bone] = [(a[bone][0] as Vector3).lerp(b[bone][0], weight), (a[bone][1] as Quaternion).slerp(b[bone][1], weight)]
		else:
			out[bone] = a[bone]
	return out


func _bone(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


func _map(keys: Array[Vector2], t: float) -> float:
	for i: int in keys.size() - 1:
		if t <= keys[i + 1].x:
			return remap(maxf(t, keys[i].x), keys[i].x, keys[i + 1].x, keys[i].y, keys[i + 1].y)
	return keys[-1].y


## Smooth curve through the keys.
func _curve(keys: Array[Vector2], t: float) -> float:
	for i: int in keys.size() - 1:
		if t <= keys[i + 1].x:
			var weight: float = (t - keys[i].x) / (keys[i + 1].x - keys[i].x)
			return cubic_interpolate(keys[i].y, keys[i + 1].y, keys[maxi(i - 1, 0)].y, keys[mini(i + 2, keys.size() - 1)].y, weight)
	return keys[-1].y


func _aim_direction(t: float) -> Vector3:
	var last: int = AIM_TIMES.size() - 1
	for i: int in last:
		if t <= AIM_TIMES[i + 1]:
			var weight: float = (t - AIM_TIMES[i]) / (AIM_TIMES[i + 1] - AIM_TIMES[i])
			return AIM_DIRECTIONS[i].cubic_interpolate(
					AIM_DIRECTIONS[i + 1], AIM_DIRECTIONS[maxi(i - 1, 0)], AIM_DIRECTIONS[mini(i + 2, last)], weight)
	return AIM_DIRECTIONS[last]


# ----------------------------------------------------------------- recording

func _new_clip(length: float) -> Animation:
	var clip: Animation = Animation.new()
	clip.length = length
	for bone: int in _boss_skeleton.get_bone_count():
		for type: Animation.TrackType in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			clip.track_set_path(clip.add_track(type), NodePath(TRACK_ROOT + _boss_skeleton.get_bone_name(bone)))
	return clip


## Adds one key for each bone. The root bone also takes the move of `body` away from `origin`,
## the place where the body of the fighter stands in the game.
func _record(clip: Animation, body: Node3D, skeleton: Skeleton3D, origin: Transform3D, t: float) -> void:
	var inside: Transform3D = body.global_transform.affine_inverse() * skeleton.global_transform
	var moved: Transform3D = inside.affine_inverse() * (origin.affine_inverse() * body.global_transform) * inside
	for bone: int in skeleton.get_bone_count():
		var place: Vector3 = skeleton.get_bone_pose_position(bone)
		var turn: Quaternion = skeleton.get_bone_pose_rotation(bone)
		if skeleton.get_bone_parent(bone) < 0:
			var pose: Transform3D = moved * Transform3D(Basis(turn), place)
			place = pose.origin
			turn = pose.basis.get_rotation_quaternion()
		clip.position_track_insert_key(bone * 2, t, place)
		clip.rotation_track_insert_key(bone * 2 + 1, t, turn)


func _finish(clip: Animation, anim: StringName, events: Array[Array]) -> bool:
	clip.optimize()
	var track: int = clip.add_track(Animation.TYPE_METHOD)
	clip.track_set_path(track, NodePath("AnimationEvents"))
	for event: Array in events:
		clip.track_insert_key(track, event[1], {"method": event[0], "args": []})
	var path: String = OUT_DIR + String(anim) + ".res"
	var uid: int = ResourceLoader.get_resource_uid(path)
	if ResourceSaver.save(clip, path) != OK:
		push_error("Save failed: %s" % path)
		return false
	ResourceSaver.set_uid(path, uid if uid != ResourceUID.INVALID_ID else ResourceUID.create_id())
	print("%s length=%.2f tracks=%d" % [anim, clip.length, clip.get_track_count()])
	return true
