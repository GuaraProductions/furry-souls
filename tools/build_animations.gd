extends SceneTree
## Builds the model animations (.res) and the two model scenes (.tscn).
## Run: & $env:GODOT4_BIN --headless --path . -s res://tools/build_animations.gd
## Run `--headless --import` once before the first run (the scene text reads
## the UIDs of the glTF files and of the scripts). Re-running gives the same
## result: existing UIDs are kept.
##
## Pipeline for each animation in MAPPING:
##   1. join the source clips (the next clip starts where the last one ended);
##   2. find the hit window (speed of bone hand_r above a threshold);
##   3. remap time with a piecewise linear map (cut, scale, separate wind-up);
##   4. rewrite the track paths to the Skeleton3D inside the model scene;
##   5. add the method track for AnimationEvents and save the .res.

const OUT_DIR: String = "res://game/entity/models/animations/"
const MODELS_DIR: String = "res://game/entity/models/"
const LIBRARIES: Dictionary = {
	"ual": "res://assets/quaternius/ual/UAL1_Standard.glb",
	"ual2": "res://assets/quaternius/ual2/UAL2_Standard.glb",
}
const MODEL_SCRIPT: String = "res://game/entity/models/character_model.gd"
const EVENTS_SCRIPT: String = "res://game/system/animation/animation_events.gd"
const PLAYER_GLTF: String = "res://assets/quaternius/ubc/base/Superhero_Male_FullBody.gltf"
const ENEMY_GLTF: String = "res://assets/quaternius/ubc/base/Superhero_Female_FullBody.gltf"

## Name of the glTF instance in the model scenes. The AnimationPlayer root is the scene root.
const MODEL_NODE: String = "Model"
const SOURCE_SKELETON: String = "Armature/Skeleton3D"
const EVENTS_NODE: String = "AnimationEvents"
const HAND_BONE: StringName = &"hand_r"

## Hit window detection.
const SPEED_STEP: float = 1.0 / 120.0
const SPEED_SPAN: int = 2  # samples on each side for the central difference
const HIT_THRESHOLD_RATIO: float = 0.2  # of the peak speed
const HIT_MIN_WINDOW: float = 0.12  # seconds in the final animation
const END_EVENT_MARGIN: float = 0.01  # action_end is this far before the end

## Mapping table. Keys per entry:
##   parts       [library, clip] pairs, joined in order
##   end         optional: cut the joined clip at this source time (seconds)
##   length      target length in seconds (omit to keep the source length)
##   loop        true: loop mode linear, no action_end
##   hit         true: add hitbox_on/hitbox_off at the detected swing
##   windup      enemy: seconds before hitbox_on in the final animation
##   swing_scale enemy: time scale of the swing (hit window) part
##   events      fixed events {method: time in the final animation}
## Without `loop`, the animation gets action_end at the end.
## Dictionary values are mixed types, so the table is untyped (Variant).
const MAPPING: Dictionary = {
	AnimNames.IDLE: {"parts": [["ual", "Sword_Idle"]], "loop": true},
	AnimNames.JOG: {"parts": [["ual", "Jog_Fwd"]], "loop": true},
	AnimNames.SPRINT: {"parts": [["ual", "Sprint"]], "loop": true},
	AnimNames.ROLL: {
		"parts": [["ual", "Roll"]], "length": 0.8,
		"events": {AnimationEvents.METHOD_IFRAMES_ON: 0.10, AnimationEvents.METHOD_IFRAMES_OFF: 0.45},
	},
	AnimNames.ATTACK_LIGHT_1: {
		"parts": [["ual2", "Sword_Regular_A"], ["ual2", "Sword_Regular_A_Rec"]],
		"length": 0.8, "hit": true,
	},
	AnimNames.ATTACK_LIGHT_2: {
		"parts": [["ual2", "Sword_Regular_B"], ["ual2", "Sword_Regular_B_Rec"]],
		"length": 0.85, "hit": true,
	},
	AnimNames.ATTACK_HEAVY: {"parts": [["ual2", "Sword_Regular_C"]], "length": 1.2, "hit": true},
	AnimNames.BLOCK: {"parts": [["ual2", "Idle_Shield"]], "loop": true},
	AnimNames.BLOCK_HIT: {"parts": [["ual2", "Sword_Block"]], "length": 0.5},
	AnimNames.GUARD_BREAK: {"parts": [["ual2", "Idle_Shield_Break"]], "length": 1.0},
	AnimNames.DRINK: {
		"parts": [["ual2", "Consume"]], "length": 1.4,
		"events": {AnimationEvents.METHOD_HEAL_POINT: 0.8},
	},
	AnimNames.HIT: {"parts": [["ual", "Hit_Chest"]], "length": 0.4},
	# DEATH also gets action_end (the package brief asks for it on every one-shot).
	AnimNames.DEATH: {"parts": [["ual", "Death01"]]},
	AnimNames.ENEMY_ATTACK_A: {
		"parts": [["ual2", "Sword_Regular_A"], ["ual2", "Sword_Regular_A_Rec"]],
		"length": 1.2, "hit": true, "windup": 0.5, "swing_scale": 1.0,
	},
	AnimNames.ENEMY_ATTACK_B: {
		"parts": [["ual2", "Sword_Heavy_Combo"]], "end": 0.8,
		"length": 1.8, "hit": true, "windup": 1.0, "swing_scale": 1.0,
	},
}

## Scene table. `shield` adds %ShieldSocket. `tint` overrides the body material.
const SCENES: Dictionary = {
	"player_model": {
		"root": "PlayerModel", "gltf": PLAYER_GLTF, "body": "SuperHero_Male", "body_index": 2,
		"animations": AnimNames.PLAYER_ANIMATIONS, "shield": true, "tint": Color(0, 0, 0, 0),
	},
	"enemy_basic_model": {
		"root": "EnemyBasicModel", "gltf": ENEMY_GLTF, "body": "Superhero_Female", "body_index": 2,
		"animations": AnimNames.ENEMY_BASIC_ANIMATIONS, "shield": false, "tint": Color(0.35, 0.04, 0.06, 1),
	},
}

# Sword: blade along +Z of hand_r (measured: the fist grip axis; the fingers point +Y).
const SWORD_TRANSFORM: String = "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.06, 0.35)"
# Shield: disc normal along -X of hand_l (measured in the Idle_Shield pose: -X is the model front).
const SHIELD_TRANSFORM: String = "Transform3D(0, -1, 0, 1, 0, 0, 0, 0, 1, -0.08, 0.05, 0)"
# The imported glTF faces +Z. Rotate it half a turn so that the model faces -Z.
const FACE_NEG_Z: String = "Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 0)"

var _source_clips: Dictionary = {}  # library -> {clip name -> Animation}
var _skeleton: Skeleton3D
var _report: Array[String] = []
var _saved_uids: Dictionary = {}  # path -> UID set in this run (the UID cache is not refreshed yet)


func _init() -> void:
	_load_sources()
	var ok: bool = _skeleton != null
	if ok:
		for anim_name: StringName in MAPPING:
			ok = _build_animation(anim_name, MAPPING[anim_name]) and ok
		for scene_id: String in SCENES:
			ok = _write_scene(scene_id, SCENES[scene_id]) and ok
	for line in _report:
		print(line)
	quit(0 if ok else 1)


func _load_sources() -> void:
	for lib: String in LIBRARIES:
		var inst: Node = (load(LIBRARIES[lib]) as PackedScene).instantiate()
		var player: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
		var clips: Dictionary = {}
		for clip_name in player.get_animation_list():
			clips[String(clip_name)] = player.get_animation(clip_name)
		_source_clips[lib] = clips
	var model: Node = (load(PLAYER_GLTF) as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]


# ---------------------------------------------------------------- animations

func _build_animation(anim_name: StringName, cfg: Dictionary) -> bool:
	var raw: Animation = _join(cfg["parts"])
	var end_raw: float = cfg.get("end", raw.length)
	var window: Vector2 = Vector2.ZERO
	var crumbs: Array[Vector2] = [Vector2(0.0, 0.0)]
	var target: float = cfg.get("length", end_raw)
	var is_loop: bool = cfg.get("loop", false)
	if cfg.get("hit", false):
		var swing_scale: float = cfg.get("swing_scale", target / end_raw)
		window = _hit_window(raw, end_raw, swing_scale)
		if cfg.has("windup"):
			var swing: float = (window.y - window.x) * swing_scale
			crumbs.append(Vector2(window.x, cfg["windup"]))
			crumbs.append(Vector2(window.y, cfg["windup"] + swing))
	crumbs.append(Vector2(end_raw, target))
	var out: Animation = _remap(raw, crumbs)
	out.loop_mode = Animation.LOOP_LINEAR if is_loop else Animation.LOOP_NONE
	var events: Dictionary = {}
	if cfg.get("hit", false):
		events[AnimationEvents.METHOD_HITBOX_ON] = _map_time(crumbs, window.x)
		events[AnimationEvents.METHOD_HITBOX_OFF] = _map_time(crumbs, window.y)
	events.merge(cfg.get("events", {}))
	if not is_loop:
		events[AnimationEvents.METHOD_ACTION_END] = target - END_EVENT_MARGIN
	_add_event_track(out, events)
	_report.append("%s length=%.3f events=%s" % [anim_name, out.length, _format_events(events)])
	return _save(out, OUT_DIR + String(anim_name) + ".res")


func _format_events(events: Dictionary) -> String:
	var parts: Array[String] = []
	for method: StringName in events:
		parts.append("%s@%.3f" % [method, events[method]])
	return ", ".join(parts)


## Join the clips: each next clip starts where the previous one ended.
func _join(parts: Array) -> Animation:
	var joined: Animation = Animation.new()
	var offset: float = 0.0
	for part: Array in parts:
		var clip: Animation = _source_clips[part[0]][part[1]]
		for ti in clip.get_track_count():
			var type: int = clip.track_get_type(ti)
			var path: NodePath = clip.track_get_path(ti)
			var out_ti: int = joined.find_track(path, type)
			if out_ti == -1:
				out_ti = joined.add_track(type)
				joined.track_set_path(out_ti, path)
				joined.track_set_interpolation_type(out_ti, clip.track_get_interpolation_type(ti))
			for ki in clip.track_get_key_count(ti):
				_insert_key(joined, out_ti, clip.track_get_key_time(ti, ki) + offset,
						clip.track_get_key_value(ti, ki))
		offset += clip.length
	joined.length = offset
	return joined


func _insert_key(anim: Animation, track: int, time: float, value: Variant) -> void:
	# Variant: the value type depends on the track type (Vector3 or Quaternion).
	match anim.track_get_type(track):
		Animation.TYPE_POSITION_3D:
			anim.position_track_insert_key(track, time, value)
		Animation.TYPE_ROTATION_3D:
			anim.rotation_track_insert_key(track, time, value)
		Animation.TYPE_SCALE_3D:
			anim.scale_track_insert_key(track, time, value)
		_:
			push_error("Unsupported track type %d" % anim.track_get_type(track))


func _sample(anim: Animation, track: int, time: float) -> Variant:
	# Variant: Vector3 or Quaternion, by track type.
	match anim.track_get_type(track):
		Animation.TYPE_POSITION_3D:
			return anim.position_track_interpolate(track, time)
		Animation.TYPE_ROTATION_3D:
			return anim.rotation_track_interpolate(track, time)
		_:
			return anim.scale_track_interpolate(track, time)


## Piecewise linear map from source time to final time. `crumbs` holds (source, final) points.
func _map_time(crumbs: Array[Vector2], time: float) -> float:
	for i in range(1, crumbs.size()):
		if time <= crumbs[i].x or i == crumbs.size() - 1:
			var a: Vector2 = crumbs[i - 1]
			var b: Vector2 = crumbs[i]
			return a.y + (time - a.x) / (b.x - a.x) * (b.y - a.y)
	return time


## Cut and re-time the raw clip with the crumbs. Rewrites the track paths.
func _remap(raw: Animation, crumbs: Array[Vector2]) -> Animation:
	var src_end: float = crumbs[crumbs.size() - 1].x
	var out: Animation = Animation.new()
	out.length = crumbs[crumbs.size() - 1].y
	for ti in raw.get_track_count():
		var out_ti: int = out.add_track(raw.track_get_type(ti))
		var path: String = MODEL_NODE + "/" + String(raw.track_get_path(ti))
		out.track_set_path(out_ti, NodePath(path))
		out.track_set_interpolation_type(out_ti, raw.track_get_interpolation_type(ti))
		# Key at the start and at the end (sampled), plus every source key between.
		_insert_key(out, out_ti, 0.0, _sample(raw, ti, 0.0))
		for ki in raw.track_get_key_count(ti):
			var t: float = raw.track_get_key_time(ti, ki)
			if t > 0.0 and t < src_end:
				_insert_key(out, out_ti, _map_time(crumbs, t), raw.track_get_key_value(ti, ki))
		_insert_key(out, out_ti, out.length, _sample(raw, ti, src_end))
	return out


func _add_event_track(anim: Animation, events: Dictionary) -> void:
	var track: int = anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(track, NodePath(EVENTS_NODE))
	for method: StringName in events:
		anim.track_insert_key(track, events[method], {"method": method, "args": []})


# ----------------------------------------------------------------- hit window

## Hand speed (m/s) sampled every SPEED_STEP seconds over [0, end_raw].
func _hand_speeds(raw: Animation, end_raw: float) -> PackedFloat32Array:
	var bone: int = _skeleton.find_bone(HAND_BONE)
	var count: int = int(end_raw / SPEED_STEP) + 1
	var positions: PackedVector3Array = PackedVector3Array()
	for i in count:
		positions.append(_bone_origin(raw, minf(i * SPEED_STEP, end_raw), bone))
	var speeds: PackedFloat32Array = PackedFloat32Array()
	for i in count:
		var lo: int = maxi(i - SPEED_SPAN, 0)
		var hi: int = mini(i + SPEED_SPAN, count - 1)
		speeds.append(positions[lo].distance_to(positions[hi]) / ((hi - lo) * SPEED_STEP))
	return speeds


## Bone origin in the skeleton (model) space for the pose of `anim` at `time`.
func _bone_origin(anim: Animation, time: float, bone: int) -> Vector3:
	var chain: Array[int] = []
	var current: int = bone
	while current != -1:
		chain.push_front(current)
		current = _skeleton.get_bone_parent(current)
	var xf: Transform3D = Transform3D.IDENTITY
	for bone_idx in chain:
		xf = xf * _local_pose(anim, time, bone_idx)
	return xf.origin


func _local_pose(anim: Animation, time: float, bone: int) -> Transform3D:
	var rest: Transform3D = _skeleton.get_bone_rest(bone)
	var base: String = "%s:%s" % [SOURCE_SKELETON, _skeleton.get_bone_name(bone)]
	var pos: Vector3 = rest.origin
	var rot: Quaternion = rest.basis.get_rotation_quaternion()
	var scl: Vector3 = rest.basis.get_scale()
	var track: int = anim.find_track(NodePath(base), Animation.TYPE_POSITION_3D)
	if track != -1:
		pos = anim.position_track_interpolate(track, time)
	track = anim.find_track(NodePath(base), Animation.TYPE_ROTATION_3D)
	if track != -1:
		rot = anim.rotation_track_interpolate(track, time)
	track = anim.find_track(NodePath(base), Animation.TYPE_SCALE_3D)
	if track != -1:
		scl = anim.scale_track_interpolate(track, time)
	return Transform3D(Basis(rot).scaled(scl), pos)


## Source-time window around the speed peak where the speed stays above the threshold.
## It is widened so that the final window is at least HIT_MIN_WINDOW long.
func _hit_window(raw: Animation, end_raw: float, scale: float) -> Vector2:
	var speeds: PackedFloat32Array = _hand_speeds(raw, end_raw)
	var peak_idx: int = 0
	for i in speeds.size():
		if speeds[i] > speeds[peak_idx]:
			peak_idx = i
	var threshold: float = speeds[peak_idx] * HIT_THRESHOLD_RATIO
	var lo: int = peak_idx
	while lo > 0 and speeds[lo - 1] >= threshold:
		lo -= 1
	var hi: int = peak_idx
	while hi < speeds.size() - 1 and speeds[hi + 1] >= threshold:
		hi += 1
	var on_raw: float = lo * SPEED_STEP
	var off_raw: float = hi * SPEED_STEP
	var missing: float = HIT_MIN_WINDOW / scale - (off_raw - on_raw)
	if missing > 0.0:
		on_raw -= missing * 0.5
		off_raw += missing * 0.5
	return Vector2(clampf(on_raw, SPEED_STEP, end_raw), clampf(off_raw, SPEED_STEP, end_raw))


# --------------------------------------------------------------------- saving

func _save(res: Resource, path: String) -> bool:
	var uid: int = ResourceLoader.get_resource_uid(path)  # -1 when the file has no UID yet
	var err: int = ResourceSaver.save(res, path)
	if err != OK:
		push_error("Save failed (%d): %s" % [err, path])
		return false
	if uid == ResourceUID.INVALID_ID:
		uid = ResourceUID.create_id()
	ResourceSaver.set_uid(path, uid)
	_saved_uids[path] = uid
	return true


# --------------------------------------------------------------------- scenes

func _uid_text(path: String) -> String:
	var uid: int = _saved_uids.get(path, ResourceLoader.get_resource_uid(path))
	if uid == ResourceUID.INVALID_ID:
		push_error("No UID for %s (run --import first)" % path)
		return ""
	return ResourceUID.id_to_text(uid)


func _write_scene(scene_id: String, cfg: Dictionary) -> bool:
	var path: String = MODELS_DIR + scene_id + ".tscn"
	var scene_uid: String = _existing_scene_uid(path)
	if scene_uid.is_empty():
		scene_uid = ResourceUID.id_to_text(ResourceUID.create_id())
	var anims: Array = cfg["animations"]
	var has_tint: bool = cfg["tint"].a > 0.0
	var steps: int = 4 + anims.size() + 5
	var t: String = '[gd_scene load_steps=%d format=3 uid="%s"]\n\n' % [steps, scene_uid]
	t += '[ext_resource type="Script" uid="%s" path="%s" id="1_model"]\n' % [_uid_text(MODEL_SCRIPT), MODEL_SCRIPT]
	t += '[ext_resource type="PackedScene" uid="%s" path="%s" id="2_gltf"]\n' % [_uid_text(cfg["gltf"]), cfg["gltf"]]
	t += '[ext_resource type="Script" uid="%s" path="%s" id="3_events"]\n' % [_uid_text(EVENTS_SCRIPT), EVENTS_SCRIPT]
	for anim_name: StringName in anims:
		var res_path: String = OUT_DIR + String(anim_name) + ".res"
		t += '[ext_resource type="Animation" uid="%s" path="%s" id="anim_%s"]\n' % [_uid_text(res_path), res_path, anim_name]
	t += '\n[sub_resource type="AnimationLibrary" id="AnimationLibrary_main"]\n_data = {\n'
	var entries: Array[String] = []
	for anim_name: StringName in anims:
		entries.append('&"%s": ExtResource("anim_%s")' % [anim_name, anim_name])
	t += ",\n".join(entries) + "\n}\n\n"
	t += '[sub_resource type="BoxMesh" id="BoxMesh_sword"]\nsize = Vector3(0.06, 0.06, 0.9)\n\n'
	t += '[sub_resource type="StandardMaterial3D" id="Material_sword"]\nalbedo_color = Color(0.72, 0.74, 0.8, 1)\nmetallic = 0.8\nroughness = 0.35\n\n'
	if cfg["shield"]:
		t += '[sub_resource type="CylinderMesh" id="CylinderMesh_shield"]\ntop_radius = 0.28\nbottom_radius = 0.28\nheight = 0.05\nradial_segments = 24\nrings = 1\n\n'
		t += '[sub_resource type="StandardMaterial3D" id="Material_shield"]\nalbedo_color = Color(0.4, 0.26, 0.12, 1)\nroughness = 0.8\n\n'
	if has_tint:
		var c: Color = cfg["tint"]
		t += '[sub_resource type="StandardMaterial3D" id="Material_tint"]\nalbedo_color = Color(%s, %s, %s, 1)\nroughness = 0.85\n\n' % [c.r, c.g, c.b]
	t += '[node name="%s" type="Node3D"]\nscript = ExtResource("1_model")\n\n' % cfg["root"]
	t += '[node name="%s" parent="." instance=ExtResource("2_gltf")]\ntransform = %s\n\n' % [MODEL_NODE, FACE_NEG_Z]
	var skeleton: String = MODEL_NODE + "/" + SOURCE_SKELETON
	if has_tint:
		t += '[node name="%s" parent="%s" index="%d"]\nsurface_material_override/0 = SubResource("Material_tint")\n\n' % [cfg["body"], skeleton, cfg["body_index"]]
	t += _socket_text(skeleton, "WeaponSocket", "hand_r", "Sword", "BoxMesh_sword", "Material_sword", SWORD_TRANSFORM)
	if cfg["shield"]:
		t += _socket_text(skeleton, "ShieldSocket", "hand_l", "Shield", "CylinderMesh_shield", "Material_shield", SHIELD_TRANSFORM)
	t += '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nunique_name_in_owner = true\nlibraries = {\n&"": SubResource("AnimationLibrary_main")\n}\n\n'
	t += '[node name="AnimationEvents" type="Node" parent="."]\nunique_name_in_owner = true\nscript = ExtResource("3_events")\n\n'
	t += '[editable path="%s"]\n' % MODEL_NODE
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return false
	file.store_string(t)
	file.close()
	_report.append("scene %s written" % path)
	return true


func _socket_text(skeleton: String, socket: String, bone: String, mesh_name: String,
		mesh_res: String, material_res: String, xf: String) -> String:
	var t: String = '[node name="%s" type="BoneAttachment3D" parent="%s"]\nunique_name_in_owner = true\nbone_name = "%s"\n\n' % [socket, skeleton, bone]
	t += '[node name="%s" type="MeshInstance3D" parent="%s/%s"]\ntransform = %s\nmesh = SubResource("%s")\nsurface_material_override/0 = SubResource("%s")\n\n' % [mesh_name, skeleton, socket, xf, mesh_res, material_res]
	return t


func _existing_scene_uid(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var head: String = FileAccess.get_file_as_string(path).get_slice("\n", 0)
	var rx: RegEx = RegEx.create_from_string('uid="(uid://[a-z0-9]+)"')
	var m: RegExMatch = rx.search(head)
	return m.get_string(1) if m != null else ""
