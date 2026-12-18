class_name DevBossCommands
extends RefCounted
## Console command `boss`: start the encounter, jump to phase 2, set health, force an attack.

#region Constants & Signals
## Subcommands of `boss`. The typed name is the key in lower case.
enum Sub { START, PHASE, HP, ATTACK }

const USAGE: String = "boss: usage: boss start | phase 2 | hp <n> | attack <id>"
const PHASE_TWO: String = "2"
## Health below the phase 2 threshold, so rounding cannot leave the boss in phase 1.
const PHASE_MARGIN: float = 1.0
#endregion


#region Static Helpers
## Every subcommand name, in enum order (Tab words).
static func subcommand_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for key: String in Sub.keys():
		names.append(key.to_lower())
	return names


static func phase_two_health(max_health: float, threshold: float) -> float:
	## A health value that is under the phase threshold (never below 1).
	return maxf(1.0, max_health * threshold - PHASE_MARGIN)


static func run(boss: Boss, arguments: PackedStringArray) -> PackedStringArray:
	if arguments.is_empty():
		return PackedStringArray([USAGE])
	var key: String = arguments[0].to_upper()
	if not Sub.has(key):
		return PackedStringArray([USAGE])
	match Sub[key]:
		Sub.START:
			return start(boss)
		Sub.PHASE:
			return phase(boss, arguments)
		Sub.HP:
			return set_health(boss, arguments)
		Sub.ATTACK:
			return attack(boss, arguments)
	return PackedStringArray([USAGE])


static func start(boss: Boss) -> PackedStringArray:
	if boss.encounter == null:
		return PackedStringArray(["boss: the boss has no encounter"])
	if boss.encounter.status != BossEncounter.Status.INACTIVE:
		return PackedStringArray(["boss: the encounter is already %s" % status_name(boss)])
	boss.encounter.start()
	return PackedStringArray(["boss: encounter started"])


static func phase(boss: Boss, arguments: PackedStringArray) -> PackedStringArray:
	if arguments.size() != 2 or arguments[1] != PHASE_TWO:
		return PackedStringArray(["boss: usage: boss phase 2"])
	var reason: String = fight_error(boss)
	if not reason.is_empty():
		return PackedStringArray([reason])
	if boss.phase != 1 or boss.moveset == null:
		return PackedStringArray(["boss: already in phase 2 (or no moveset)"])
	boss.stats.health = phase_two_health(boss.stats.max_health, boss.moveset.phase_threshold)
	return PackedStringArray(["boss: health %d, phase 2 starts" % int(boss.stats.health)])


static func set_health(boss: Boss, arguments: PackedStringArray) -> PackedStringArray:
	var value: float = DevPlayerCommands.parse_amount(
		arguments.slice(1), 1.0, boss.stats.max_health)
	if is_nan(value):
		return PackedStringArray(["boss: usage: boss hp <1 to %d> (kill ends the fight)" % int(
			boss.stats.max_health)])
	boss.stats.health = value
	return PackedStringArray(["boss: health %d" % int(value)])


static func attack(boss: Boss, arguments: PackedStringArray) -> PackedStringArray:
	var ids: PackedStringArray = boss.attack_ids()
	var reason: String = fight_error(boss)
	if not reason.is_empty():
		return PackedStringArray([reason])
	if arguments.size() != 2:
		return PackedStringArray(["boss: usage: boss attack <%s>" % "|".join(ids)])
	if not boss.force_attack(StringName(arguments[1])):
		return PackedStringArray(["boss: no attack '%s' (%s)" % [arguments[1], ", ".join(ids)]])
	return PackedStringArray(["boss: attack %s" % arguments[1]])


static func fight_error(boss: Boss) -> String:
	## Why `phase` and `attack` cannot run now, or "".
	if boss.encounter == null or not boss.encounter.is_active():
		return "boss: the encounter is not active (boss start)"
	return ""


static func status_name(boss: Boss) -> String:
	return String(BossEncounter.Status.keys()[boss.encounter.status]).to_lower()
#endregion
