# gdlint:ignore-file:todo-comment
class_name DevCommandId
extends RefCounted
## The developer-console commands. The typed name of a command is its enum key in
## lower case (`Id.SETHP` -> "sethp"). Every key needs an entry in
## `DevCommands.command_help` and a `_cmd_<name>` method (built-in ones excepted);
## `test_dev_commands.gd` checks both.

enum Id {
	BOSS, 
	BUG, 
	BUGS, 
	CLEAR, 
	EXEC, 
	FIND, 
	FREEZE, 
	GETPOS, 
	GOD, 
	GOTO, 
	HEAL, 
	HELP, 
	KILL, 
	LOG,
	REST, 
	SETHP, 
	SETPOS, 
	SETSTAMINA, 
	SPAWN, 
	TIMESCALE,
}

## Not an id: `parse` returns it for an unknown name.
const NONE: int = -1


## The typed name of a command.
static func name_of(id: Id) -> String:
	return String(Id.keys()[id]).to_lower()


## The id of a typed name (any case), or `NONE`.
static func parse(text: String) -> int:
	var key: String = text.to_upper()
	return Id[key] if Id.has(key) else NONE


## Every command name, in enum order.
static func all_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for key: String in Id.keys():
		names.append(key.to_lower())
	return names
