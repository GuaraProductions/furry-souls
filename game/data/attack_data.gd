class_name AttackData
extends Resource
## One attack. The hit window is not here: it is in the method track of the animation
## (AnimationEvents.hitbox_on / hitbox_off).

#region Exports
## Animation name. Use a value from AnimNames.
@export var animation: StringName = &""

@export_group("Damage")
@export_range(0.0, 500.0, 1.0) var damage: float = 15.0
## Seconds the target cannot act after a hit that is not blocked.
@export_range(0.0, 3.0, 0.05) var stagger_time: float = 0.4

## Posture damage for targets with a PostureComponent. Negative = use damage.
@export_range(-1.0, 500.0, 1.0) var posture_damage: float = -1.0

@export_group("On block")
## Stamina that a block of this attack costs. Negative = use damage.
@export_range(-1.0, 500.0, 1.0) var block_cost: float = -1.0

@export_group("On hit")
## True: the attacker hits with its body (a shove), not with the weapon. No blood.
@export var uses_body: bool = false
## Meters that the hit pushes the target away, blocked or not. 0 = no push.
@export_range(0.0, 10.0, 0.1) var push_distance: float = 0.0
## True: this hit stops the attack of a basic enemy. False: the enemy flinches and goes on.
## The boss ignores it: only a posture break stops the boss.
@export var interrupts: bool = false
## True: a hit that is not blocked throws the target to the ground (no stagger).
@export var knockdown: bool = false
## True: a hand that catches the player. A shield does not stop it.
@export var grabs: bool = false
## Seconds that both fighters freeze at contact, blocked or not. 0 = no freeze.
@export_range(0.0, 0.3, 0.01) var hit_stop: float = 0.05
## Camera shake strength. 0 = no shake, 1 = maximum. With shake_radius 0, the camera
## shakes when the player gives this hit. A hit that the player takes shakes by its damage (CombatFeel).
@export_range(0.0, 1.0, 0.05) var camera_shake: float = 0.0
## Meters. More than 0: the AoE impact shakes every camera inside this radius,
## hit or not. The shake is camera_shake at the center and 0 at the radius.
@export_range(0.0, 50.0, 0.5) var shake_radius: float = 0.0

@export_group("Sound")
## Swing sound. Null = the default swing sound of the fighter (CombatFeel).
@export var swing_sound: AudioStream

@export_group("Cost")
@export_range(0.0, 200.0, 1.0) var stamina_cost: float = 15.0

@export_group("Movement")
## Meters the attacker moves forward during the attack (code-driven, no root motion).
## Enemies and the boss move only with the swing: keep reach - stop_distance covered.
@export_range(0.0, 10.0, 0.1) var move_distance: float = 0.5

@export_group("Leap")
## Apex height in meters of a leap. 0 = not a leap. The animation must have the
## takeoff and aoe_on events: the attacker leaves the ground at takeoff and lands at aoe_on.
@export_range(0.0, 10.0, 0.1) var leap_height: float = 0.0

@export_group("AI")
## Maximum distance at which the AI selects this attack.
@export_range(0.0, 20.0, 0.1) var reach: float = 2.0
## Minimum distance at which the AI selects this attack (0 = no minimum).
## Gap closers (dash, leap) use it so that they do not come out at close range.
@export_range(0.0, 20.0, 0.1) var min_reach: float = 0.0
#endregion


#region Public API
## Posture damage of this attack: posture_damage, or damage when it is negative.
func posture_amount() -> float:
	return damage if posture_damage < 0.0 else posture_damage


## Stamina cost of a block: block_cost, or damage when it is negative.
func block_amount() -> float:
	return damage if block_cost < 0.0 else block_cost


## True when the distance is between min_reach and reach (both included).
func in_range(distance: float) -> bool:
	return distance >= min_reach and distance <= reach
#endregion
