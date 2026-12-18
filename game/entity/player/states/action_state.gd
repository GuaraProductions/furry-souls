class_name ActionState
extends PlayerState
## One-shot action. It ends on AnimationEvents.action_ended. If the animation ends
## and the event does not come, it ends after a short grace time.

#region Constants & Signals
const FALLBACK_FRAMES: int = 3
#endregion

#region State
## False for states where the player cannot act (hit, guard break).
var buffers_input: bool = true

var _anim: StringName = &""
var _fallback_left: int = -1
#endregion


#region Lifecycle
func enter(_msg: Dictionary) -> void:
	_fallback_left = -1
	_bind(_events.action_ended, _on_action_ended)
	_bind(_model.animation_finished, _on_animation_finished)
	player.input_state.buffer.clear()


func physics_update(_delta: float) -> void:
	if _fallback_left > 0:
		_fallback_left -= 1
		if _fallback_left == 0:
			_end()


func handle_input(event: InputEvent) -> void:
	if buffers_input:
		player.input_state.buffer_event(event)
#endregion


#region Helpers
func _play(anim: StringName) -> void:
	_anim = anim
	_model.play(anim)


func _end() -> void:
	_fallback_left = -1
	player.finish_action()
#endregion


#region Signal Handlers
func _on_action_ended() -> void:
	_end()


func _on_animation_finished(anim: StringName) -> void:
	if anim == _anim:
		_fallback_left = FALLBACK_FRAMES
#endregion
