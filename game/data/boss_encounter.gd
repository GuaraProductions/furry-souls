class_name BossEncounter
extends Resource
## Shared state of one boss fight. Use only the file on disk (boss_encounter.tres) so
## that the fog gate, the boss and the HUD share the same instance.
## The state lives until a new game starts (no save to disk): a defeated boss stays dead.

signal started
signal defeated
## The fight went back to inactive (the player died or rested).
signal reset_done

enum Status { INACTIVE, ACTIVE, DEFEATED }

## Name in the boss health bar.
@export var boss_name: String = ""

var status: Status = Status.INACTIVE


func is_active() -> bool:
	return status == Status.ACTIVE


func is_defeated() -> bool:
	return status == Status.DEFEATED


## The player went through the fog. Only from INACTIVE.
func start() -> void:
	if status != Status.INACTIVE:
		return
	status = Status.ACTIVE
	started.emit()


## The boss died. Only from ACTIVE.
func defeat() -> void:
	if status != Status.ACTIVE:
		return
	status = Status.DEFEATED
	defeated.emit()


## Back to INACTIVE after a death or a rest. A defeated boss stays defeated.
func reset() -> void:
	if status != Status.ACTIVE:
		return
	status = Status.INACTIVE
	reset_done.emit()


## A new game: back to INACTIVE from any status, so a defeated boss lives again.
func start_new_game() -> void:
	status = Status.INACTIVE
	reset_done.emit()
