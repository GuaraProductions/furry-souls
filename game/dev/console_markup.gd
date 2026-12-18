# gdlint:ignore-file:todo-comment
class_name ConsoleMarkup
extends RefCounted
## BBCode for the developer console. Plain text (command answers, log entries,
## names) goes through `escape`, so a `[` never reads as a tag.

#region Constants & Signals
const COLOR_ACCENT: String = "#7ac7ff"
const COLOR_ARGUMENT: String = "#c9a7ff"
const COLOR_SELECTED: String = "#ffd27a"
const COLOR_DIM: String = "#8a8a8a"
const COLOR_ECHO: String = "#9fe09f"
const COLOR_WARN: String = "#ffd27a"
const COLOR_ERROR: String = "#ff7a7a"
## Log text color per `LogEntry.Level` (DEBUG, INFO, WARN, ERROR); "" keeps the default.
const LEVEL_COLORS: PackedStringArray = [COLOR_DIM, "", COLOR_WARN, COLOR_ERROR]
## Table rows alternate between these backgrounds (odd, even).
const ROW_BG: String = "#ffffff0d,#00000000"
const HEADER_BG: String = "#ffffff26"
## Space around each table cell in pixels: left, top, right, bottom.
const CELL_PADDING: String = "4,1,24,1"
## A command answer starts with "<word>: "; the word is highlighted.
const PREFIX_SEPARATOR: String = ": "
const SPACE: String = " "
#endregion


#region Static Helpers
static func escape(text: String) -> String:
	return text.replace("[", "[lb]")


static func color(bbcode: String, hex: String) -> String:
	## `bbcode` is not escaped here: escape plain text first.
	return "[color=%s]%s[/color]" % [hex, bbcode]


static func echo(line: String) -> String:
	## The typed line, as the log repeats it.
	return color(escape(line), COLOR_ECHO)


static func line(text: String) -> String:
	## A plain command answer: the "<word>: " prefix is highlighted.
	var gap: int = text.find(PREFIX_SEPARATOR)
	if gap <= 0 or text.substr(0, gap).contains(SPACE):
		return escape(text)
	var prefix: String = color(escape(text.substr(0, gap + 1)), COLOR_ACCENT)
	return prefix + escape(text.substr(gap + 1))


static func log_entry(entry: LogEntry) -> String:
	## A log entry, colored by its level.
	var text: String = escape(entry.format())
	var hex: String = LEVEL_COLORS[entry.level] if entry.level < LEVEL_COLORS.size() else ""
	return text if hex.is_empty() else color(text, hex)


static func table(header: PackedStringArray, rows: Array[PackedStringArray]) -> String:
	## One column per header title. Row cells are BBCode: escape them first.
	var cells: PackedStringArray = PackedStringArray()
	for title: String in header:
		cells.append("[cell bg=%s padding=%s][b]%s[/b][/cell]" % [HEADER_BG, CELL_PADDING, escape(title)])
	for row: PackedStringArray in rows:
		for cell: String in row:
			cells.append("[cell bg=%s padding=%s]%s[/cell]" % [ROW_BG, CELL_PADDING, cell])
	return "[table=%d]%s[/table]" % [header.size(), "".join(cells)]
#endregion
