class_name IssueReport
extends RefCounted
## Builds the data of one bug report (the `issue.json` file). Pure static helpers:
## every group is empty when its source is null, so a report can be written from
## a half-loaded game.

#region Constants & Signals
const MAX_SLUG: int = 40
const EMPTY_SLUG: String = "note"
const ID_DIGITS: int = 4
const ID_FORMAT: String = "%04d"
const FOLDER_FORMAT: String = "%s-%s"
const COORD_STEP: float = 0.01
const YAW_STEP: float = 0.1
const CODE_A: int = 97
const CODE_Z: int = 122
const CODE_0: int = 48
const CODE_9: int = 57

const KEY_ID: String = "id"
const KEY_NOTE: String = "note"
const KEY_TIME: String = "time"
const KEY_SCENE: String = "scene"
const KEY_PLAYER: String = "player"
const KEY_BOSS: String = "boss"
const KEY_ENEMIES: String = "enemies"
const KEY_TIME_SCALE: String = "time_scale"
const KEY_CONSOLE: String = "console"
const KEY_LOG: String = "log"
const KEY_SCREENSHOT: String = "screenshot"
const KEY_POSITION: String = "position"
const KEY_YAW: String = "yaw"
const KEY_STATE: String = "state"
const KEY_HEALTH: String = "health"
const KEY_MAX_HEALTH: String = "max_health"
const KEY_STAMINA: String = "stamina"
const KEY_FLASKS: String = "flasks"
const KEY_GOD: String = "god"
const KEY_PHASE: String = "phase"
const KEY_POSTURE: String = "posture"
const KEY_ENCOUNTER: String = "encounter"
const KEY_NAME: String = "name"
#endregion


#region Static Helpers
static func slug(note: String) -> String:
	## Lower-case letters and digits; other runs become one dash.
	var out: String = ""
	var pending_dash: bool = false
	for character: String in note.to_lower():
		var code: int = character.unicode_at(0)
		if (code >= CODE_A and code <= CODE_Z) or (code >= CODE_0 and code <= CODE_9):
			if pending_dash and not out.is_empty():
				out += "-"
			pending_dash = false
			out += character
		else:
			pending_dash = true
	out = out.substr(0, MAX_SLUG).trim_suffix("-")
	return out if not out.is_empty() else EMPTY_SLUG


static func folder_name(id: int, note: String) -> String:
	return FOLDER_FORMAT % [ID_FORMAT % id, slug(note)]


static func next_id(folders: PackedStringArray) -> int:
	## One more than the highest `<NNNN>-` prefix among `folders`.
	var highest: int = 0
	for folder: String in folders:
		var prefix: String = folder.left(ID_DIGITS)
		if prefix.is_valid_int() and folder.substr(ID_DIGITS, 1) == "-":
			highest = maxi(highest, prefix.to_int())
	return highest + 1


static func vector_array(value: Vector3) -> Array[float]:
	return [snappedf(value.x, COORD_STEP), snappedf(value.y, COORD_STEP), snappedf(value.z, COORD_STEP)]


static func player_data(player: Player) -> Dictionary:
	if player == null:
		return {}
	return {
		KEY_POSITION: vector_array(player.global_position),
		KEY_YAW: snappedf(rad_to_deg(player.rotation.y), YAW_STEP),
		KEY_STATE: String(player.state_machine.current_name()),
		KEY_HEALTH: player.stats.health,
		KEY_MAX_HEALTH: player.stats.max_health,
		KEY_STAMINA: player.stats.stamina,
		KEY_FLASKS: player.stats.flask_charges,
		KEY_GOD: player.health.invulnerable,
	}


static func boss_data(boss: Boss) -> Dictionary:
	if boss == null:
		return {}
	var status: String = ""
	if boss.encounter != null:
		status = String(BossEncounter.Status.keys()[boss.encounter.status]).to_lower()
	return {
		KEY_STATE: DevWorldCommands.state_of(boss),
		KEY_PHASE: boss.phase,
		KEY_HEALTH: boss.stats.health,
		KEY_MAX_HEALTH: boss.stats.max_health,
		KEY_POSTURE: snappedf(boss.posture_ratio(), COORD_STEP),
		KEY_ENCOUNTER: status,
		KEY_POSITION: vector_array(boss.global_position),
	}


static func enemies_data(enemies: Array[Node]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for node: Node in enemies:
		var enemy: EnemyBasic = node as EnemyBasic
		if enemy == null:
			continue
		rows.append({
			KEY_NAME: String(enemy.name),
			KEY_STATE: DevWorldCommands.state_of(enemy),
			KEY_HEALTH: enemy.stats.health,
			KEY_POSITION: vector_array(enemy.global_position),
		})
	return rows


static func build(context: Dictionary) -> Dictionary:
	## `context` keys: id, note, time, scene, player (Player), boss (Boss), enemies
	## (Array[Node]), time_scale, console, log, screenshot. All are optional.
	return {
		KEY_ID: str(context.get(KEY_ID, "")),
		KEY_NOTE: str(context.get(KEY_NOTE, "")),
		KEY_TIME: str(context.get(KEY_TIME, "")),
		KEY_SCENE: str(context.get(KEY_SCENE, "")),
		KEY_PLAYER: player_data(context.get(KEY_PLAYER) as Player),
		KEY_BOSS: boss_data(context.get(KEY_BOSS) as Boss),
		KEY_ENEMIES: enemies_data(context.get(KEY_ENEMIES, [] as Array[Node])),
		KEY_TIME_SCALE: float(context.get(KEY_TIME_SCALE, 1.0)),
		KEY_CONSOLE: context.get(KEY_CONSOLE, PackedStringArray()),
		KEY_LOG: context.get(KEY_LOG, PackedStringArray()),
		KEY_SCREENSHOT: context.get(KEY_SCREENSHOT),
	}
#endregion
