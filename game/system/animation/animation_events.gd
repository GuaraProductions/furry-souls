class_name AnimationEvents
extends Node
## Target of the method tracks in the animations. The AnimationPlayer calls the
## methods at the keyframe times. Each method emits a past-tense signal.
## The entity connects to the signals. Put this node in the model scene and
## name it %AnimationEvents.

#region Constants & Signals
signal hitbox_enabled
signal hitbox_disabled
signal iframes_started
signal iframes_ended
signal heal_reached
signal action_ended
## The attack is over and the follow-through starts: the attacker can act again or is open.
signal recovery_started
## Area attack (for example the impact of a leap). The entity turns its area hitbox on and off.
signal aoe_enabled
signal aoe_disabled
## The feet leave the ground (for example the start of a leap).
signal took_off

## Method names that the method tracks may call. The animation test uses this list.
const METHOD_HITBOX_ON: StringName = &"hitbox_on"
const METHOD_HITBOX_OFF: StringName = &"hitbox_off"
const METHOD_IFRAMES_ON: StringName = &"iframes_on"
const METHOD_IFRAMES_OFF: StringName = &"iframes_off"
const METHOD_HEAL_POINT: StringName = &"heal_point"
const METHOD_ACTION_END: StringName = &"action_end"
const METHOD_RECOVERY_START: StringName = &"recovery_start"
const METHOD_AOE_ON: StringName = &"aoe_on"
const METHOD_AOE_OFF: StringName = &"aoe_off"
const METHOD_TAKEOFF: StringName = &"takeoff"
#endregion


#region Public API
func hitbox_on() -> void:
	hitbox_enabled.emit()


func hitbox_off() -> void:
	hitbox_disabled.emit()


func iframes_on() -> void:
	iframes_started.emit()


func iframes_off() -> void:
	iframes_ended.emit()


func heal_point() -> void:
	heal_reached.emit()


func action_end() -> void:
	action_ended.emit()


func recovery_start() -> void:
	recovery_started.emit()


func aoe_on() -> void:
	aoe_enabled.emit()


func aoe_off() -> void:
	aoe_disabled.emit()


func takeoff() -> void:
	took_off.emit()
#endregion
