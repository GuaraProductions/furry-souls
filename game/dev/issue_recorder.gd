class_name IssueRecorder
extends Node
## Writes one bug report (note, state, screenshot, log) under `reports/issues`.
## The `bug` console command asks Main to call `record`; an agent fixes the issue later.

#region Constants & Signals
const REPORTS_DIR: String = "res://reports/issues"
const FALLBACK_DIR: String = "user://issues"
const REPORT_FILE: String = "issue.json"
const SCREENSHOT_FILE: String = "screenshot.png"
const GDIGNORE_FILE: String = ".gdignore"
const HEADLESS: String = "headless"
const EDITOR_FEATURE: String = "editor"
const LOG_LINES: int = 50
const NOTE_PREVIEW: int = 60
const JSON_INDENT: String = "\t"
#endregion

#region Exports
@export var output_dir: String = ""
#endregion

#region State
var _level: Node = null
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
#endregion


#region Public API
func bind(level: Node) -> void:
	_level = level


func output_root() -> String:
	if not output_dir.is_empty():
		return output_dir
	if OS.has_feature(EDITOR_FEATURE):
		return ProjectSettings.globalize_path(REPORTS_DIR)
	return FALLBACK_DIR


## Saves a report folder. Returns its absolute path, or "" when it could not be written.
func record(note: String, frame: Image, console_lines: PackedStringArray) -> String:
	var root: String = output_root()
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		GameLogger.error(LogCategory.DEV, "bug: cannot create %s" % root)
		return ""
	_write_gdignore(root)
	var id: int = IssueReport.next_id(DirAccess.get_directories_at(root))
	var folder: String = root.path_join(IssueReport.folder_name(id, note))
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var screenshot: Variant = _save_screenshot(folder, frame)
	var report: Dictionary = IssueReport.build(_context(id, note, console_lines, screenshot))
	var file: FileAccess = FileAccess.open(folder.path_join(REPORT_FILE), FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(JSON.stringify(report, JSON_INDENT))
	file.close()
	GameLogger.info(LogCategory.DEV, "bug: saved %s" % folder)
	return ProjectSettings.globalize_path(folder)


## One console line per saved report, oldest first.
func list() -> PackedStringArray:
	var root: String = output_root()
	var lines: PackedStringArray = PackedStringArray()
	var folders: PackedStringArray = DirAccess.get_directories_at(root)
	folders.sort()
	for folder: String in folders:
		var path: String = root.path_join(folder).path_join(REPORT_FILE)
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			var report: Dictionary = parsed
			lines.append("  #%s  %s" % [
				str(report.get(IssueReport.KEY_ID, "")),
				str(report.get(IssueReport.KEY_NOTE, "")).left(NOTE_PREVIEW),
			])
	lines.insert(0, "bugs: %d recorded in %s" % [lines.size(), root])
	return lines
#endregion


#region Helpers
func _context(
		id: int, note: String, console_lines: PackedStringArray, screenshot: Variant,
) -> Dictionary:
	var tree: SceneTree = get_tree()
	return {
		IssueReport.KEY_ID: IssueReport.ID_FORMAT % id,
		IssueReport.KEY_NOTE: note,
		IssueReport.KEY_TIME: Time.get_datetime_string_from_system(false, true),
		IssueReport.KEY_SCENE: _level.scene_file_path if _level != null else "",
		IssueReport.KEY_PLAYER: tree.get_first_node_in_group(Groups.PLAYER),
		IssueReport.KEY_BOSS: _level.find_child(DevCommands.BOSS_NODE, true, false) if _level != null else null,
		IssueReport.KEY_ENEMIES: tree.get_nodes_in_group(Groups.ENEMY),
		IssueReport.KEY_TIME_SCALE: Engine.time_scale,
		IssueReport.KEY_CONSOLE: console_lines,
		IssueReport.KEY_LOG: GameLogger.tail_lines(LOG_LINES),
		IssueReport.KEY_SCREENSHOT: screenshot,
	}


func _save_screenshot(folder: String, frame: Image) -> Variant:
	## File name when a PNG was written, else null (JSON-typed).
	var image: Image = frame
	if image == null and DisplayServer.get_name() != HEADLESS:
		image = get_viewport().get_texture().get_image()
	if image != null and image.save_png(folder.path_join(SCREENSHOT_FILE)) == OK:
		return SCREENSHOT_FILE
	return null


func _write_gdignore(root: String) -> void:
	var path: String = root.path_join(GDIGNORE_FILE)
	if FileAccess.file_exists(path):
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.close()
#endregion
