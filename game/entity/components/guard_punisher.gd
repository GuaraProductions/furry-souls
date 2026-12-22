class_name GuardPunisher
extends Node
## Watches the guard of the player for one enemy. A broken guard gives the enemy one chance
## to strike at once, before the player can act again.
## The owner calls `tick` each physics frame, and `use` when it starts the strike.

#region Exports
## Seconds between the guard break and the strike: the blade finishes its cut first.
@export_range(0.0, 1.0, 0.05) var delay: float = 0.2
#endregion

#region State
var _player: Player
var _broken_for: float = -1.0
var _used: bool = false
#endregion


#region Public API
func tick(target: Node3D, delta: float) -> void:
	_player = target as Player
	if not PlayerStates.is_in(target, PlayerStates.GUARD_BREAK):
		_broken_for = -1.0
		_used = false
		return
	_broken_for = maxf(_broken_for, 0.0) + delta


## True when a strike may start now.
func is_open() -> bool:
	return not _used and _broken_for >= delay


## Seconds until the player can act again. A strike must land before that.
func time_left() -> float:
	return _player.model.time_left() if _broken_for >= 0.0 else 0.0


func use() -> void:
	_used = true
#endregion
