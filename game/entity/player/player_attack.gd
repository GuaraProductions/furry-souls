class_name PlayerAttack
extends Node
## One player attack. Put it as a child of an AttackState (LightAttack or HeavyAttack).
## Chain attacks play in child order. A sprint attack replaces the first chain
## attack when the player attacks from Sprint.

@export var data: AttackData
## True: played when the attack starts from Sprint. It is not part of the chain.
@export var from_sprint: bool = false


func _ready() -> void:
	if data == null:
		push_warning("PlayerAttack '%s': data is null." % name)
