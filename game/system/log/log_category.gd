class_name LogCategory
extends RefCounted
## Names of the log categories.

const PLAYER: StringName = &"player"
const COMBAT: StringName = &"combat"
const AI: StringName = &"ai"
const BOSS: StringName = &"boss"
const LEVEL: StringName = &"level"
const UI: StringName = &"ui"
const DEV: StringName = &"dev"
const ENGINE: StringName = &"engine"

const ALL: Array[StringName] = [PLAYER, COMBAT, AI, BOSS, LEVEL, UI, DEV, ENGINE]
