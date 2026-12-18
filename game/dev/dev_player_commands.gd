class_name DevPlayerCommands
extends RefCounted
## Console commands that act on the player. Parsing is static and testable.

#region Constants & Signals
const SETPOS_USAGE: String = "setpos: usage: setpos x y z [yaw]"
const MIN_COORDINATES: int = 3
const MAX_COORDINATES: int = 4
const YAW_INDEX: int = 3
const SETPOS_FORMAT: String = "setpos %.2f %.2f %.2f %.1f"
#endregion


#region Static Helpers
static func parse_coordinates(arguments: PackedStringArray) -> PackedFloat64Array:
	## The numbers of `setpos x y z [yaw]`; empty when the arguments are not valid.
	var values: PackedFloat64Array = PackedFloat64Array()
	if arguments.size() < MIN_COORDINATES or arguments.size() > MAX_COORDINATES:
		return values
	for text: String in arguments:
		if not text.is_valid_float():
			return PackedFloat64Array()
		values.append(text.to_float())
	return values


static func parse_amount(arguments: PackedStringArray, low: float, high: float) -> float:
	## One number inside [low, high]; NAN when it is missing, not a number or out of range.
	if arguments.size() != 1 or not arguments[0].is_valid_float():
		return NAN
	var value: float = arguments[0].to_float()
	return value if value >= low and value <= high else NAN


static func getpos(player: Player) -> PackedStringArray:
	var position: Vector3 = player.global_position
	var line: String = SETPOS_FORMAT % [
		position.x, position.y, position.z, rad_to_deg(player.rotation.y),
	]
	return PackedStringArray([line])


static func setpos(player: Player, arguments: PackedStringArray) -> PackedStringArray:
	var values: PackedFloat64Array = parse_coordinates(arguments)
	if values.is_empty():
		return PackedStringArray([SETPOS_USAGE])
	player.global_position = Vector3(values[0], values[1], values[2])
	player.velocity = Vector3.ZERO
	if values.size() > YAW_INDEX:
		player.rotation.y = deg_to_rad(values[YAW_INDEX])
	return getpos(player)


static func god(player: Player) -> PackedStringArray:
	## Toggles no damage and infinite stamina together.
	var enabled: bool = not player.health.invulnerable
	player.health.invulnerable = enabled
	player.stamina.infinite = enabled
	return PackedStringArray(["god: %s" % ("on" if enabled else "off")])


static func heal(player: Player) -> PackedStringArray:
	player.stats.reset_health()
	return PackedStringArray(["heal: health and flasks restored"])


static func sethp(player: Player, arguments: PackedStringArray) -> PackedStringArray:
	var value: float = parse_amount(arguments, 1.0, player.stats.max_health)
	if is_nan(value):
		return PackedStringArray(["sethp: usage: sethp <1 to %d>" % int(player.stats.max_health)])
	player.stats.health = value
	return PackedStringArray(["sethp: %d" % int(value)])


static func setstamina(player: Player, arguments: PackedStringArray) -> PackedStringArray:
	var value: float = parse_amount(arguments, 0.0, player.stats.max_stamina)
	if is_nan(value):
		return PackedStringArray(["setstamina: usage: setstamina <0 to %d>" % int(player.stats.max_stamina)])
	player.stats.stamina = value
	return PackedStringArray(["setstamina: %d" % int(value)])
#endregion
