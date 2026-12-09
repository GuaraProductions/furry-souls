class_name EnemyBasicStates
extends RefCounted
## State ids of the basic enemy. They match the node names under %StateMachine.

const IDLE: StringName = &"Idle"
const CHASE: StringName = &"Chase"
const ATTACK: StringName = &"Attack"
const RECOVER: StringName = &"Recover"
const HIT: StringName = &"Hit"
const RETURN: StringName = &"Return"
const DEAD: StringName = &"Dead"
