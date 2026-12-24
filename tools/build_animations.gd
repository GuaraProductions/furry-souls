extends SceneTree
## Builds the model animations (.res) and the two model scenes (.tscn).
## Run: & $env:GODOT4_BIN --headless --path . -s res://tools/build_animations.gd
## Run `--headless --import` once before the first run (the scene text reads
## the UIDs of the glTF files and of the scripts). Run tools/build_grab.gd first: it builds
## the clips of the boss grab. Re-running gives the same
## result: existing UIDs are kept.
## Add `-- --only=<name>` to build one animation and no scene.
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
## Bone name parts left out of the pose gap report (the grip differs, and it is not visible).
const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
const SETTLE_STEPS: int = 12  # keys of the eased return to the idle pose
const AOE_DURATION: float = 0.15  # seconds between aoe_on and aoe_off
const SKIP_BLEND: float = 0.3  # source seconds of the blend across a `skip` cut
const ONLY_ARGUMENT: String = "--only="

## Jump detection: the feet are off the ground when both balls are this far above
## their height in the first frame.
const FOOT_BONES: Array[StringName] = [&"ball_l", &"ball_r"]
const GROUND_MARGIN: float = 0.04
const STEP_LIFT: float = 0.12  # a foot that rises this far starts a new step
const PELVIS_BONE: StringName = &"pelvis"
const FALL_MARGIN: float = 0.08  # body_fall: the pelvis is this close to its lowest height

## Boss tuning measured from the source clips.
const OVERHEAD_END: float = 0.9  # source seconds: the first strike of Sword_Heavy_Combo (0.40 s) plus recovery; the 2nd strike rises at 1.0 s
const LONG_COMBO_HITS: int = 4  # hand_r speed peaks of Sword_Heavy_Combo: 0.40, 1.17, 1.80, 2.57 s

## Mapping table. Keys per entry:
##   parts       [library, clip] pairs, joined in order
##   end         optional: cut the joined clip at this source time (seconds)
##   skip        optional: [from, to] source seconds removed from the middle of the joined clip
##   length      target length in seconds (omit to keep the source length).
##               With `hit`: the time of recovery_start. The follow-through comes after it
##               and plays at source speed from the last hitbox_off.
##   settle      seconds of an eased return to the idle pose, added after the last source pose
##   steps       true: add footstep when each foot comes down to the ground
##   fall        true: add body_fall when the pelvis reaches the ground
##   air         seconds from the start to body_fall
##   loop        true: loop mode linear, no action_end
##   hit         true: add hitbox_on/hitbox_off at the detected swing
##   hits        number of hit windows to detect (default 1 when `hit` is true)
##   aoe_part    index of the part whose start is the impact: adds aoe_on/aoe_off there
##   jump        {crouch, flight, recover} seconds. Finds the takeoff and the touchdown
##               from the foot heights. Holds the first pose for `crouch`, plays the
##               push-off at source speed, fits the air time into `flight`. recovery_start is
##               `recover` seconds after the touchdown; the landing plays at source speed. Adds takeoff at the takeoff and aoe_on/aoe_off at the touchdown.
##   windup      enemy: seconds before hitbox_on in the final animation
##   swing_scale enemy: time scale of the swing (hit window) part
##   events      fixed events {method: time in the final animation}
## Without `loop`, the animation gets action_end at the end.
## Dictionary values are mixed types, so the table is untyped (Variant).
const MAPPING: Dictionary = {
	AnimNames.IDLE: {"parts": [["ual", "Sword_Idle"]], "loop": true},
	AnimNames.JOG: {"parts": [["ual", "Jog_Fwd"]], "loop": true, "steps": true},
	AnimNames.SPRINT: {"parts": [["ual", "Sprint"]], "loop": true, "steps": true},
	AnimNames.ROLL: {
		"parts": [["ual", "Roll"]], "length": 0.8,
		"events": {AnimationEvents.METHOD_IFRAMES_ON: 0.10, AnimationEvents.METHOD_IFRAMES_OFF: 0.45},
	},
	AnimNames.ATTACK_LIGHT_1: {
		"parts": [["ual2", "Sword_Regular_A"], ["ual2", "Sword_Regular_A_Rec"]],
		"length": 0.6, "hit": true,
	},
	AnimNames.ATTACK_LIGHT_2: {
		"parts": [["ual2", "Sword_Regular_B"], ["ual2", "Sword_Regular_B_Rec"]],
		"length": 0.65, "hit": true,
	},
	AnimNames.ATTACK_LIGHT_3: {"parts": [["ual", "Sword_Attack"]], "length": 0.7, "hit": true},
	AnimNames.ATTACK_HEAVY: {"parts": [["ual2", "Sword_Regular_C"]], "length": 1.2, "hit": true},
	# The overhead strike of Sword_Heavy_Combo (the same cut as BOSS_OVERHEAD).
	AnimNames.ATTACK_HEAVY_2: {
		"parts": [["ual2", "Sword_Heavy_Combo"]], "end": OVERHEAD_END, "length": 1.3, "hit": true,
		"settle": 0.5,
	},
	AnimNames.ATTACK_SPRINT_LIGHT: {"parts": [["ual2", "Sword_Dash"]], "length": 1.0, "hit": true},
	# Short crouch, leap, land. The player leaves the ground at takeoff and lands at aoe_on.
	AnimNames.ATTACK_SPRINT_HEAVY: {
		"parts": [["ual2", "NinjaJump_Start"], ["ual2", "NinjaJump_Land"]],
		"jump": {"crouch": 0.15, "flight": 0.55, "recover": 0.7},
	},
	AnimNames.BLOCK: {"parts": [["ual2", "Idle_Shield"]], "loop": true},
	AnimNames.BLOCK_HIT: {"parts": [["ual2", "Sword_Block"]], "length": 0.5},
	AnimNames.GUARD_BREAK: {"parts": [["ual2", "Idle_Shield_Break"]], "length": 1.4},
	AnimNames.DRINK: {
		"parts": [["ual2", "Consume"]], "length": 1.4,
		"events": {AnimationEvents.METHOD_HEAL_POINT: 0.8},
	},
	AnimNames.HIT: {"parts": [["ual", "Hit_Chest"]], "length": 0.4},
	# Kneels at the bonfire and stands up. Most of the long hand work in the middle is cut.
	AnimNames.REST: {"parts": [["ual", "Fixing_Kneeling"]], "skip": [1.1, 4.16], "length": 1.75, "settle": 0.3},
	# Thrown back to the ground, then stands up.
	AnimNames.KNOCKDOWN: {"parts": [["ual2", "Hit_Knockback"], ["ual2", "LayToIdle"]], "length": 2.2, "fall": true},
	# The same clip with more time in the air: the state lifts the body meanwhile.
	AnimNames.LAUNCHED: {
		"parts": [["ual2", "Hit_Knockback"], ["ual2", "LayToIdle"]], "length": 2.5, "fall": true, "air": 0.5,
	},
	AnimNames.STAND_UP: {"parts": [["ual2", "LayToIdle"]], "length": 1.3},
	# DEATH also gets action_end (the package brief asks for it on every one-shot).
	AnimNames.DEATH: {"parts": [["ual", "Death01"]], "fall": true},
	AnimNames.ENEMY_ATTACK_A: {
		"parts": [["ual2", "Sword_Regular_A"], ["ual2", "Sword_Regular_A_Rec"]],
		"length": 1.2, "hit": true, "windup": 0.5, "swing_scale": 1.0,
	},
	AnimNames.ENEMY_ATTACK_B: {
		"parts": [["ual2", "Sword_Heavy_Combo"]], "end": 0.8,
		"length": 1.8, "hit": true, "windup": 1.0, "swing_scale": 1.0, "settle": 0.5,
	},
	AnimNames.ENEMY_ATTACK_COMBO: {
		"parts": [
			["ual2", "Sword_Regular_A"],
			["ual2", "Sword_Regular_B"],
			["ual2", "Sword_Regular_B_Rec"],
		],
		"length": 1.9, "hit": true, "hits": 2, "windup": 0.55, "swing_scale": 1.0,
	},
	# Shoulder charge against a player who stays glued.
	AnimNames.ENEMY_SHOVE: {
		"parts": [["ual2", "Shield_Dash"]], "length": 1.0, "hit": true, "windup": 0.5, "swing_scale": 1.0,
	},
	# Boss. IDLE, JOG and DEATH are shared with the clips above.
	AnimNames.BOSS_OVERHEAD: {
		"parts": [["ual2", "Sword_Heavy_Combo"]], "end": OVERHEAD_END,
		"length": 1.8, "hit": true, "windup": 0.9, "swing_scale": 1.0, "settle": 0.6,
	},
	AnimNames.BOSS_COMBO: {
		"parts": [["ual2", "Sword_Regular_Combo"]], "length": 2.4, "hit": true, "hits": 3,
		"windup": 0.6, "swing_scale": 1.0,
	},
	AnimNames.BOSS_DASH: {
		"parts": [["ual2", "Sword_Dash"]], "length": 1.7, "hit": true, "windup": 0.8, "swing_scale": 1.0,
	},
	AnimNames.BOSS_SHOVE: {
		"parts": [["ual2", "Shield_Dash"]], "length": 1.1, "hit": true, "windup": 0.55, "swing_scale": 1.0,
	},
	# Crouch, jump, land. The boss leaves the ground at takeoff and lands at aoe_on
	# (the frames where the feet leave and touch the ground).
	AnimNames.BOSS_LEAP: {
		"parts": [["ual2", "NinjaJump_Start"], ["ual2", "NinjaJump_Land"]],
		"jump": {"crouch": 0.4, "flight": 0.8, "recover": 1.0},
	},
	AnimNames.BOSS_LONG_COMBO: {
		"parts": [["ual2", "Sword_Heavy_Combo"]], "length": 3.4, "hit": true, "hits": LONG_COMBO_HITS,
		"windup": 0.6, "swing_scale": 1.0,
	},
	AnimNames.BOSS_QUICK_SLASH: {
		"parts": [["ual", "Sword_Attack"]],
		"length": 1.0, "hit": true, "windup": 0.35, "swing_scale": 1.0,
	},
	AnimNames.BOSS_PHASE_SHIFT: {"parts": [["ual", "Spell_Simple_Enter"]], "length": 1.5},
	AnimNames.BOSS_POSTURE_BREAK: {"parts": [["ual2", "Idle_Shield_Break"]], "length": 2.0},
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
	"boss_model": {
		"root": "BossModel", "gltf": PLAYER_GLTF, "body": "SuperHero_Male", "body_index": 2,
		"animations": AnimNames.BOSS_ANIMATIONS, "shield": false, "tint": Color(0.165, 0.149, 0.2, 1),
		"scale": 1.6, "sword_length": 1.0, "sword_transform": BOSS_SWORD_TRANSFORM,
	},
}

# Sword: blade along +Z of hand_r (measured: the fist grip axis; the fingers point +Y).
const SWORD_TRANSFORM: String = "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.06, 0.35)"
# Boss sword: 1.0 m blade at scale 1.6 is 1.6 m in the world.
const BOSS_SWORD_TRANSFORM: String = "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.06, 0.4)"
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
		var only: StringName = _only_name()
		if not only.is_empty() and not MAPPING.has(only):
			push_error("Unknown animation: %s" % only)
			ok = false
		for anim_name: StringName in MAPPING:
			if only.is_empty() or anim_name == only:
				ok = _build_animation(anim_name, MAPPING[anim_name]) and ok
		if only.is_empty():
			for scene_id: String in SCENES:
				ok = _write_scene(scene_id, SCENES[scene_id]) and ok
	for line in _report:
		print(line)
	quit(0 if ok else 1)


## The animation name of `--only=`, or empty to build everything.
func _only_name() -> StringName:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ONLY_ARGUMENT):
			return StringName(argument.trim_prefix(ONLY_ARGUMENT))
	return &""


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
	if cfg.has("skip"):
		raw = _skip(raw, Vector2(cfg["skip"][0], cfg["skip"][1]))
	var end_raw: float = cfg.get("end", raw.length)
	var windows: Array[Vector2] = []
	var crumbs: Array[Vector2] = [Vector2(0.0, 0.0)]
	var target: float = cfg.get("length", end_raw)
	var is_loop: bool = cfg.get("loop", false)
	if cfg.get("hit", false):
		var swing_scale: float = cfg.get("swing_scale", target / end_raw)
		windows = _hit_windows(raw, end_raw, swing_scale, cfg.get("hits", 1))
		if cfg.has("windup"):
			var swing: float = (windows[0].y - windows[0].x) * swing_scale
			crumbs.append(Vector2(windows[0].x, cfg["windup"]))
			crumbs.append(Vector2(windows[0].y, cfg["windup"] + swing))
	if cfg.has("air"):
		crumbs.append(Vector2(_find_fall(raw, end_raw), cfg["air"]))
	if cfg.has("jump"):
		crumbs = _jump_crumbs(raw, end_raw, cfg["jump"])
	else:
		crumbs.append(Vector2(end_raw, target))
	var recovery: float = -1.0
	if cfg.has("jump"):
		recovery = crumbs[3].y + float(cfg["jump"]["recover"])
		crumbs[4].y = maxf(crumbs[3].y + end_raw - crumbs[3].x, recovery)
	elif not windows.is_empty():
		recovery = target
		_release_follow_through(crumbs, windows[windows.size() - 1].y, end_raw, recovery)
	target = crumbs[crumbs.size() - 1].y
	var out: Animation = _remap(raw, crumbs)
	if recovery >= 0.0:
		_report.append("  recovery=%.3f end=%.3f pose gap to idle=%.0f deg" % [
				recovery, target, _pose_gap(raw, end_raw)])
	if cfg.has("settle"):
		_add_settle(out, cfg["settle"])
		target = out.length
	out.loop_mode = Animation.LOOP_LINEAR if is_loop else Animation.LOOP_NONE
	var events: Array[Array] = []  # [method, time] pairs; a method can repeat
	for window in windows:
		events.append([AnimationEvents.METHOD_HITBOX_ON, _map_time(crumbs, window.x)])
		events.append([AnimationEvents.METHOD_HITBOX_OFF, _map_time(crumbs, window.y)])
	if cfg.has("aoe_part"):
		var impact: float = _map_time(crumbs, _part_start(cfg["parts"], cfg["aoe_part"]))
		events.append([AnimationEvents.METHOD_AOE_ON, impact])
		events.append([AnimationEvents.METHOD_AOE_OFF, impact + AOE_DURATION])
	if cfg.has("jump"):
		# Crumbs of a jump: start, crouch end, takeoff, touchdown, end.
		events.append([AnimationEvents.METHOD_TAKEOFF, crumbs[2].y])
		events.append([AnimationEvents.METHOD_AOE_ON, crumbs[3].y])
		events.append([AnimationEvents.METHOD_AOE_OFF, crumbs[3].y + AOE_DURATION])
	if recovery >= 0.0:
		events.append([AnimationEvents.METHOD_RECOVERY_START, minf(recovery, target - 2.0 * END_EVENT_MARGIN)])
	if cfg.get("steps", false):
		for time: float in _find_steps(raw):
			events.append([AnimationEvents.METHOD_FOOTSTEP, _map_time(crumbs, time)])
	if cfg.get("fall", false):
		events.append([AnimationEvents.METHOD_BODY_FALL, _map_time(crumbs, _find_fall(raw, end_raw))])
	var fixed: Dictionary = cfg.get("events", {})
	for method: StringName in fixed:
		events.append([method, fixed[method]])
	if not is_loop:
		events.append([AnimationEvents.METHOD_ACTION_END, target - END_EVENT_MARGIN])
	_add_event_track(out, events)
	_report.append("%s length=%.3f events=%s" % [anim_name, out.length, _format_events(events)])
	return _save(out, OUT_DIR + String(anim_name) + ".res")


## Replaces the last crumb: from the last hitbox_off, the clip plays at source speed.
## It is never shorter than the recovery time.
func _release_follow_through(crumbs: Array[Vector2], off_raw: float, end_raw: float, recovery: float) -> void:
	var off: float = _map_time(crumbs, off_raw)
	crumbs.pop_back()
	if crumbs[crumbs.size() - 1].x < off_raw - 0.0001:
		crumbs.append(Vector2(off_raw, off))
	crumbs.append(Vector2(end_raw, maxf(off + end_raw - off_raw, recovery)))


## Largest bone angle (degrees) between the pose of `raw` at `time` and the idle pose.
func _pose_gap(raw: Animation, time: float) -> float:
	var idle: Animation = _join(MAPPING[AnimNames.IDLE]["parts"])
	var widest: float = 0.0
	for ti in raw.get_track_count():
		if raw.track_get_type(ti) != Animation.TYPE_ROTATION_3D:
			continue
		var bone: String = String(raw.track_get_path(ti)).get_slice(":", 1)
		if FINGERS.any(func(part: String) -> bool: return bone.contains(part)):
			continue
		var other: int = idle.find_track(raw.track_get_path(ti), Animation.TYPE_ROTATION_3D)
		if other != -1:
			var from: Quaternion = raw.rotation_track_interpolate(ti, time)
			widest = maxf(widest, from.angle_to(idle.rotation_track_interpolate(other, 0.0)))
	return rad_to_deg(widest)


## Adds an eased move from the last pose to the first pose of the idle animation.
func _add_settle(out: Animation, seconds: float) -> void:
	var idle: Animation = _join(MAPPING[AnimNames.IDLE]["parts"])
	var start: float = out.length
	out.length = start + seconds
	for ti in out.get_track_count():
		var source: NodePath = NodePath(String(out.track_get_path(ti)).trim_prefix(MODEL_NODE + "/"))
		var other: int = idle.find_track(source, out.track_get_type(ti))
		if other == -1:
			continue
		# Variant: Vector3 or Quaternion, by track type.
		var from: Variant = _sample(out, ti, start)
		var to: Variant = _sample(idle, other, 0.0)
		for step in range(1, SETTLE_STEPS + 1):
			var part: float = float(step) / SETTLE_STEPS
			var eased: float = smoothstep(0.0, 1.0, part)
			var value: Variant = from.slerp(to, eased) if from is Quaternion else from.lerp(to, eased)
			_insert_key(out, ti, start + seconds * part, value)


func _format_events(events: Array[Array]) -> String:
	var parts: Array[String] = []
	for event in events:
		parts.append("%s@%.3f" % [event[0], event[1]])
	return ", ".join(parts)


## Source time where the part with this index starts in the joined clip.
func _part_start(parts: Array, index: int) -> float:
	var offset: float = 0.0
	for i in index:
		offset += (_source_clips[parts[i][0]][parts[i][1]] as Animation).length
	return offset


## Crumbs of a jump: hold the first pose (zero-width source segment), push off at
## source speed, then fit the air time and the landing into the configured lengths.
func _jump_crumbs(raw: Animation, end_raw: float, jump: Dictionary) -> Array[Vector2]:
	var times: Vector2 = _find_jump(raw, end_raw)
	var crouch: float = jump["crouch"]
	var lift: float = crouch + times.x
	var land: float = lift + float(jump["flight"])
	_report.append("  jump source: takeoff=%.3f touchdown=%.3f" % [times.x, times.y])
	return [Vector2(0.0, 0.0), Vector2(0.0, crouch), Vector2(times.x, lift),
			Vector2(times.y, land), Vector2(end_raw, land + float(jump["recover"]))]


## Source times (takeoff, touchdown): the first time both feet are off the ground,
## then the first time after it that a foot is back on the ground.
func _find_jump(raw: Animation, end_raw: float) -> Vector2:
	var ground: float = _feet_height(raw, 0.0) + GROUND_MARGIN
	var takeoff: float = -1.0
	var t: float = 0.0
	while t <= end_raw:
		var off_ground: bool = _feet_height(raw, t) > ground
		if takeoff < 0.0 and off_ground:
			takeoff = t
		elif takeoff >= 0.0 and not off_ground:
			return Vector2(takeoff, t)
		t += SPEED_STEP
	push_error("Jump not found: takeoff=%.3f" % takeoff)
	return Vector2(maxf(takeoff, 0.0), end_raw)


## Times at which each foot comes down to the ground in a walk or run loop.
func _find_steps(raw: Animation) -> Array[float]:
	var times: Array[float] = []
	for bone_name: StringName in FOOT_BONES:
		var bone: int = _skeleton.find_bone(bone_name)
		var lowest: float = INF
		var t: float = 0.0
		while t < raw.length:
			lowest = minf(lowest, _bone_origin(raw, t, bone).y)
			t += SPEED_STEP
		# Two rounds: the first one only finds out if the foot is up at the start of the loop.
		# The foot must rise to STEP_LIFT before it can step again, so a rolling foot steps once.
		var was_up: bool = false
		for round_index: int in 2:
			t = 0.0
			while t < raw.length:
				var height: float = _bone_origin(raw, t, bone).y - lowest
				if height > STEP_LIFT:
					was_up = true
				elif was_up and height < GROUND_MARGIN:
					was_up = false
					if round_index == 1:
						times.append(t)
				t += SPEED_STEP
	times.sort()
	return times


## Time at which the pelvis first comes near its lowest height.
func _find_fall(raw: Animation, end_raw: float) -> float:
	var bone: int = _skeleton.find_bone(PELVIS_BONE)
	var lowest: float = INF
	var t: float = 0.0
	while t < end_raw:
		lowest = minf(lowest, _bone_origin(raw, t, bone).y)
		t += SPEED_STEP
	t = 0.0
	while t < end_raw and _bone_origin(raw, t, bone).y > lowest + FALL_MARGIN:
		t += SPEED_STEP
	return t


## Height of the lower foot ball in the skeleton space.
func _feet_height(raw: Animation, time: float) -> float:
	var lowest: float = INF
	for bone_name: StringName in FOOT_BONES:
		lowest = minf(lowest, _bone_origin(raw, time, _skeleton.find_bone(bone_name)).y)
	return lowest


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


## Removes the source time from span.x to span.y. The pose blends across in SKIP_BLEND.
func _skip(raw: Animation, span: Vector2) -> Animation:
	var removed: float = span.y - span.x - SKIP_BLEND
	var out: Animation = Animation.new()
	out.length = raw.length - removed
	for ti in raw.get_track_count():
		var out_ti: int = out.add_track(raw.track_get_type(ti))
		out.track_set_path(out_ti, raw.track_get_path(ti))
		out.track_set_interpolation_type(out_ti, raw.track_get_interpolation_type(ti))
		for ki in raw.track_get_key_count(ti):
			var t: float = raw.track_get_key_time(ti, ki)
			if t < span.x:
				_insert_key(out, out_ti, t, raw.track_get_key_value(ti, ki))
			elif t > span.y:
				_insert_key(out, out_ti, t - removed, raw.track_get_key_value(ti, ki))
		_insert_key(out, out_ti, span.x, _sample(raw, ti, span.x))
		_insert_key(out, out_ti, span.x + SKIP_BLEND, _sample(raw, ti, span.y))
	return out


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
			if is_equal_approx(a.x, b.x):  # a hold: the source time stands still
				return a.y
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
		# Key at each crumb, so that a hold keeps its pose and each segment starts on its pose.
		for ci in range(1, crumbs.size() - 1):
			_insert_key(out, out_ti, crumbs[ci].y, _sample(raw, ti, crumbs[ci].x))
	return out


func _add_event_track(anim: Animation, events: Array[Array]) -> void:
	var track: int = anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(track, NodePath(EVENTS_NODE))
	for event in events:
		anim.track_insert_key(track, event[1], {"method": event[0], "args": []})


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


## `count` hit windows, sorted by time. Each one is around a speed peak; no two overlap.
func _hit_windows(raw: Animation, end_raw: float, scale: float, count: int) -> Array[Vector2]:
	if count <= 1:
		return [_hit_window(raw, end_raw, scale)]
	var speeds: PackedFloat32Array = _hand_speeds(raw, end_raw)
	var taken: PackedByteArray = PackedByteArray()
	taken.resize(speeds.size())
	var out: Array[Vector2] = []
	for n in count:
		var peak_idx: int = -1
		for i in speeds.size():
			if taken[i] == 0 and (peak_idx == -1 or speeds[i] > speeds[peak_idx]):
				peak_idx = i
		if peak_idx == -1:
			break
		var threshold: float = speeds[peak_idx] * HIT_THRESHOLD_RATIO
		var lo: int = peak_idx
		while lo > 0 and taken[lo - 1] == 0 and speeds[lo - 1] >= threshold:
			lo -= 1
		var hi: int = peak_idx
		while hi < speeds.size() - 1 and taken[hi + 1] == 0 and speeds[hi + 1] >= threshold:
			hi += 1
		for i in range(lo, hi + 1):
			taken[i] = 1
		out.append(Vector2(lo * SPEED_STEP, hi * SPEED_STEP))
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return _widen_windows(out, end_raw, scale)


## Make each window at least HIT_MIN_WINDOW long in the final animation, without overlaps.
func _widen_windows(windows: Array[Vector2], end_raw: float, scale: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in windows.size():
		var missing: float = maxf(HIT_MIN_WINDOW / scale - (windows[i].y - windows[i].x), 0.0)
		var floor_t: float = SPEED_STEP if i == 0 else (out[i - 1].y + SPEED_STEP)
		var ceil_t: float = end_raw if i == windows.size() - 1 else (windows[i + 1].x - SPEED_STEP)
		out.append(Vector2(maxf(windows[i].x - missing * 0.5, floor_t), minf(windows[i].y + missing * 0.5, ceil_t)))
	return out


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
	t += '[sub_resource type="BoxMesh" id="BoxMesh_sword"]\nsize = Vector3(0.06, 0.06, %s)\n\n' % cfg.get("sword_length", 0.9)
	t += '[sub_resource type="StandardMaterial3D" id="Material_sword"]\nalbedo_color = Color(0.72, 0.74, 0.8, 1)\nmetallic = 0.8\nroughness = 0.35\n\n'
	if cfg["shield"]:
		t += '[sub_resource type="CylinderMesh" id="CylinderMesh_shield"]\ntop_radius = 0.28\nbottom_radius = 0.28\nheight = 0.05\nradial_segments = 24\nrings = 1\n\n'
		t += '[sub_resource type="StandardMaterial3D" id="Material_shield"]\nalbedo_color = Color(0.4, 0.26, 0.12, 1)\nroughness = 0.8\n\n'
	if has_tint:
		var c: Color = cfg["tint"]
		t += '[sub_resource type="StandardMaterial3D" id="Material_tint"]\nalbedo_color = Color(%s, %s, %s, 1)\nroughness = 0.85\n\n' % [c.r, c.g, c.b]
	t += '[node name="%s" type="Node3D"]\nscript = ExtResource("1_model")\n\n' % cfg["root"]
	var face: String = FACE_NEG_Z
	if cfg.has("scale"):
		var k: float = cfg["scale"]
		face = "Transform3D(%s, 0, 0, 0, %s, 0, 0, 0, %s, 0, 0, 0)" % [-k, k, -k]
	t += '[node name="%s" parent="." instance=ExtResource("2_gltf")]\ntransform = %s\n\n' % [MODEL_NODE, face]
	var skeleton: String = MODEL_NODE + "/" + SOURCE_SKELETON
	if has_tint:
		t += '[node name="%s" parent="%s" index="%d"]\nsurface_material_override/0 = SubResource("Material_tint")\n\n' % [cfg["body"], skeleton, cfg["body_index"]]
	t += _socket_text(skeleton, "WeaponSocket", "hand_r", "Sword", "BoxMesh_sword", "Material_sword", cfg.get("sword_transform", SWORD_TRANSFORM))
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
