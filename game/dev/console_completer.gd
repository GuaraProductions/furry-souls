class_name ConsoleCompleter
extends RefCounted
## Tab completion for the developer console: the command name, then the first
## argument from the word list of that command (map names, item ids).


class Completion:
	extends RefCounted
	## The line after completion and every word that matched the prefix.
	var line: String = ""
	var matches: PackedStringArray = PackedStringArray()


#region Static Helpers
static func candidates(
	line: String,
	commands: PackedStringArray,
	argument_words: Dictionary[String, PackedStringArray],
) -> PackedStringArray:
	## Every word that the last token of `line` can become (shown while typing).
	var parts := ConsoleCommandParser.tokens(line)
	var ends_with_space := line.ends_with(" ")
	if _completes_command(parts, ends_with_space):
		return _matching(commands, "" if parts.is_empty() else parts[0])
	if parts.size() > 2 or (parts.size() == 2 and ends_with_space):
		return PackedStringArray()
	var words: PackedStringArray = argument_words.get(parts[0].to_lower(), PackedStringArray())
	return _matching(words, "" if ends_with_space else parts[-1])


static func replace_last_token(line: String, word: String) -> String:
	## `line` with its last token swapped for `word` (no trailing space).
	var parts := ConsoleCommandParser.tokens(line)
	if _completes_command(parts, line.ends_with(" ")):
		return word
	return parts[0] + " " + word


static func complete(
	line: String,
	commands: PackedStringArray,
	argument_words: Dictionary[String, PackedStringArray],
) -> Completion:
	## Completes the last token of `line`. A single match ends with a space; many
	## matches extend the token to their common prefix.
	var result := Completion.new()
	result.line = line
	result.matches = candidates(line, commands, argument_words)
	if result.matches.is_empty():
		return result
	if result.matches.size() == 1:
		result.line = replace_last_token(line, result.matches[0]) + " "
		return result
	var parts := ConsoleCommandParser.tokens(line)
	var prefix := "" if parts.is_empty() or line.ends_with(" ") else parts[-1]
	result.line = replace_last_token(line, _common_prefix(result.matches, prefix))
	return result


static func _completes_command(parts: PackedStringArray, ends_with_space: bool) -> bool:
	return parts.size() == 0 or (parts.size() == 1 and not ends_with_space)


static func _matching(words: PackedStringArray, prefix: String) -> PackedStringArray:
	var lowered := prefix.to_lower()
	var found := PackedStringArray()
	for word: String in words:
		if word.to_lower().begins_with(lowered):
			found.append(word)
	return found


static func _common_prefix(words: PackedStringArray, fallback: String) -> String:
	## The longest start that every word shares; at least the typed prefix.
	var common := words[0]
	for word: String in words:
		var length := 0
		while length < mini(common.length(), word.length()) \
				and common[length].to_lower() == word[length].to_lower():
			length += 1
		common = common.substr(0, length)
	return common if common.length() >= fallback.length() else fallback
#endregion
