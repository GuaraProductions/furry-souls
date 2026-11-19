class_name Groups
extends RefCounted
## Group names. Never write a group name as a literal string.

## Marker3D nodes that the lock-on can target (at chest height).
## An entity removes its marker from this group when it dies.
const LOCKABLE: StringName = &"lockable"
const PLAYER: StringName = &"player"
const ENEMY: StringName = &"enemy"
