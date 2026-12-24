class_name PlayerStates
extends RefCounted
## State ids of the player. They are the node names under %StateMachine.

const IDLE: StringName = &"Idle"
const JOG: StringName = &"Jog"
const SPRINT: StringName = &"Sprint"
const ROLL: StringName = &"Roll"
const LIGHT_ATTACK: StringName = &"LightAttack"
const HEAVY_ATTACK: StringName = &"HeavyAttack"
const BLOCK: StringName = &"Block"
const BLOCK_HIT: StringName = &"BlockHit"
const GUARD_BREAK: StringName = &"GuardBreak"
const DRINK: StringName = &"Drink"
const HIT: StringName = &"Hit"
const KNOCKDOWN: StringName = &"Knockdown"
const DEAD: StringName = &"Dead"
const GRABBED: StringName = &"Grabbed"
const FOG_TRAVERSE: StringName = &"FogTraverse"
const REST: StringName = &"Rest"

## Keys of the transition messages.
const KEY_STEP: StringName = &"step"
## True when the attack starts from Sprint (plays the sprint attack).
const KEY_FROM_SPRINT: StringName = &"from_sprint"
const KEY_ATTACK: StringName = &"attack"
## The attacker of a hit through a broken guard. Null for any other hit.
const KEY_LAUNCHER: StringName = &"launcher"
## The fighter that gave the hit.
const KEY_ATTACKER: StringName = &"attacker"
## True when the player dies on the ground: there is no fall to show.
const KEY_ON_GROUND: StringName = &"on_ground"


## True when `target` is a player in the state `id`. For enemies that react to the player.
static func is_in(target: Node3D, id: StringName) -> bool:
	return target is Player and (target as Player).state_machine.current_name() == id


## True when `target` is a player that is held or on the ground. Enemies wait for the stand-up.
static func is_down(target: Node3D) -> bool:
	return is_in(target, KNOCKDOWN) or is_in(target, GRABBED)


## The state after a hit that is not blocked and not lethal.
static func after_hit(attack: AttackData, guard_broken: bool) -> StringName:
	if attack.grabs:
		return GRABBED
	return KNOCKDOWN if attack.knockdown or guard_broken else HIT
