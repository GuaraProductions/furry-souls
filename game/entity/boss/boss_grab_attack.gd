class_name BossGrabAttack
extends BossAttack
## Reaches for the player. A shield does not stop the hand. A roll does.
## When the hand closes on the player, the boss throws the player over its head and to the
## ground (`slam`). When it closes on nothing, the long follow-through is an opening.
## `data` is the touch of the hand: it needs `grabs` and does no damage.

#region Exports
## The hit with the ground, at aoe_on of the throw.
@export var slam: AttackData
#endregion

#region State
var _victim: Player
#endregion


#region Lifecycle
func _ready() -> void:
	super._ready()
	if slam == null:
		push_warning("BossGrabAttack '%s': slam is null." % name)
#endregion


#region Public API
func begin(boss: Boss) -> void:
	_victim = null
	super.begin(boss)


func physics_update(boss: Boss, delta: float) -> void:
	if _victim != null:
		boss.stop()
	elif PlayerStates.is_in(boss.get_target(), PlayerStates.GRABBED):
		_throw(boss, boss.get_target() as Player)
	else:
		super.physics_update(boss, delta)


func on_aoe_enabled(boss: Boss) -> void:
	if slam == null or not PlayerStates.is_in(_victim, PlayerStates.GRABBED):
		return
	_victim.hurtbox.invulnerable = false
	boss.activate_aoe(slam)
#endregion


#region Helpers
func _throw(boss: Boss, victim: Player) -> void:
	_victim = victim
	boss.deactivate_hitbox()
	boss.stop()
	boss.play_anim(AnimNames.BOSS_GRAB_THROW, 0.05)
#endregion
