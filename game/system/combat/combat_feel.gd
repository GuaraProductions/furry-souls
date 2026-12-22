class_name CombatFeel
extends Node3D
## The moment of contact for one fighter: swing sound, short freeze (hit-stop), impact sound,
## blood or sparks.
## Put one under each fighter. The attack data gives the freeze time and the swing sound,
## so each new attack or weapon gets the same treatment.
## The owner skips its physics while `is_frozen()` and pauses its model on `freeze_changed`.

#region Constants & Signals
## The fighter must stop (true) or go on (false).
signal freeze_changed(frozen: bool)
## The fighter took damage from a hit: the owner flashes its model.
signal hurt
## This fighter gave or took a hit that shakes the view. Only the player has a camera to shake.
signal shake_requested(amount: float)
#endregion

#region Exports
@export var weapon_hitbox: Hitbox
## Optional: the hitbox of landings and stomps.
@export var area_hitbox: Hitbox
## Optional: the hitbox of shoves.
@export var body_hitbox: Hitbox
@export var hurtbox: Hurtbox

@export_group("Hit stop")
## Scales the freeze time of every attack that this fighter gives or takes. 0 = no freeze.
@export_range(0.0, 3.0, 0.1) var hit_stop_scale: float = 1.0

@export_group("Hit shake")
## Camera shake of a hit that takes the full health. A smaller hit shakes in proportion:
## with 1.0, a hit of 20 % of the health gives a shake of 0.2.
@export_range(0.0, 5.0, 0.1) var hit_shake_scale: float = 1.0
## Strongest camera shake that one hit can give.
@export_range(0.0, 1.0, 0.05) var hit_shake_limit: float = 0.6

@export_group("Sounds")
## Swing sound of the attacks that have no sound of their own.
@export var default_swing: AudioStream
## Played on the fighter that takes the hit.
@export var hurt_sound: AudioStream
@export var block_sound: AudioStream

@export_group("Effects")
## Damage that gives a full blood burst. A smaller hit gives less blood.
@export_range(1.0, 200.0, 1.0) var full_blood_damage: float = 30.0
#endregion

#region State
## Health of the fighter, for the shake of a hit it takes. Null = no such shake. Set by the owner.
var stats: CharacterStats

var _freeze_left: float = 0.0

@onready var _swing_player: AudioStreamPlayer3D = %Swing
@onready var _impact_player: AudioStreamPlayer3D = %Impact
@onready var _blood: HitBurst = %Blood
@onready var _sparks: HitBurst = %Sparks
#endregion


#region Lifecycle
func _ready() -> void:
	set_physics_process(false)
	if weapon_hitbox == null or hurtbox == null:
		push_warning("CombatFeel '%s': weapon_hitbox or hurtbox is null." % name)
		return
	weapon_hitbox.activated.connect(_on_weapon_hitbox_activated)
	weapon_hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	for extra: Hitbox in [area_hitbox, body_hitbox]:
		if extra != null:
			extra.activated.connect(_on_extra_hitbox_activated)
			extra.hit_landed.connect(_on_hitbox_hit_landed)
	hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	hurtbox.hit_blocked.connect(_on_hurtbox_hit_blocked)


# Runs only during a freeze.
func _physics_process(delta: float) -> void:
	_freeze_left -= delta
	if _freeze_left <= 0.0:
		_freeze_left = 0.0
		set_physics_process(false)
		freeze_changed.emit(false)
#endregion


#region Public API
func is_frozen() -> bool:
	return _freeze_left > 0.0


## Stops the fighter for `seconds`. A longer freeze that already runs wins.
func freeze(seconds: float) -> void:
	var wanted: float = seconds * hit_stop_scale
	if wanted <= _freeze_left:
		return
	var started: bool = not is_frozen()
	_freeze_left = wanted
	if started:
		set_physics_process(true)
		freeze_changed.emit(true)
#endregion


#region Helpers
func _play(player: AudioStreamPlayer3D, sound: AudioStream) -> void:
	if sound == null:
		return
	if player.stream != sound: # A new stream cuts the sound that still plays.
		player.stream = sound
	player.play()
#endregion


#region Signal Handlers
func _on_weapon_hitbox_activated(attack: AttackData) -> void:
	_play(_swing_player, attack.swing_sound if attack.swing_sound != null else default_swing)


func _on_extra_hitbox_activated(attack: AttackData) -> void:
	_play(_swing_player, attack.swing_sound)


func _on_hitbox_hit_landed(attack: AttackData, _blocked: bool) -> void:
	freeze(attack.hit_stop)
	if attack.camera_shake > 0.0:
		shake_requested.emit(attack.camera_shake)


func _on_hurtbox_hit_received(attack: AttackData, _attacker: Node3D) -> void:
	_play(_impact_player, hurt_sound)
	if not attack.uses_body:
		_blood.burst(hurtbox.contact_point, hurtbox.contact_direction, attack.damage / full_blood_damage)
	hurt.emit()
	freeze(attack.hit_stop)
	# An attack with a shake radius already shakes the view when it hits the ground.
	if stats != null and attack.shake_radius <= 0.0:
		shake_requested.emit(minf(attack.damage / stats.max_health * hit_shake_scale, hit_shake_limit))


func _on_hurtbox_hit_blocked(attack: AttackData, _attacker: Node3D) -> void:
	_play(_impact_player, block_sound)
	# Sparks fly back from the shield, toward the attacker.
	_sparks.burst(hurtbox.contact_point, -hurtbox.contact_direction)
	freeze(attack.hit_stop)
#endregion
