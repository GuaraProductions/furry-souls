class_name BossStates
extends RefCounted
## State ids of the boss. They match the node names under %StateMachine.

const IDLE: StringName = &"Idle"
const CHASE: StringName = &"Chase"
const ATTACK: StringName = &"Attack"
const RECOVER: StringName = &"Recover"
const PHASE_SHIFT: StringName = &"PhaseShift"
const POSTURE_BREAK: StringName = &"PostureBreak"
const DEAD: StringName = &"Dead"
