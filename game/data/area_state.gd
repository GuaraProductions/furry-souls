class_name AreaState
extends Resource
## Shared state of one area. Use only the file on disk (area_state.tres) so that
## the player, the enemies and the respawn point share the same instance.

## Emitted when the area must go back to its initial state (death or rest).
signal reset_requested


func request_reset() -> void:
	reset_requested.emit()
