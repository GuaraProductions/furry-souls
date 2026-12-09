class_name ConsoleCommandParser
extends RefCounted
## Splits a developer-console line into tokens, GoldSrc style: whitespace
## separates tokens and a double-quoted run stays one token.

const QUOTE: String = "\""


static func tokens(line: String) -> PackedStringArray:
	## Every token of the line, in order; an empty line gives none.
	var result := PackedStringArray()
	var current := ""
	var quoted := false
	for index: int in line.length():
		var character := line[index]
		if character == QUOTE:
			quoted = not quoted
			continue
		if not quoted and (character == " " or character == "\t"):
			if not current.is_empty():
				result.append(current)
				current = ""
			continue
		current += character
	if not current.is_empty():
		result.append(current)
	return result


static func command_name(line: String) -> String:
	## The first token in lower case, or "" for an empty line.
	var parts := tokens(line)
	return "" if parts.is_empty() else parts[0].to_lower()


static func arguments(line: String) -> PackedStringArray:
	## Every token after the command name.
	var parts := tokens(line)
	return parts.slice(1) if parts.size() > 1 else PackedStringArray()
