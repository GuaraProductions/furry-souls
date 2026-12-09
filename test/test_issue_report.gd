extends GutBaseTest
## The pure helpers of the bug report and the recorder that writes it.

const OUTPUT_DIR: String = "user://test_issues"

var _recorder: IssueRecorder


func before_each() -> void:
	_recorder = IssueRecorder.new()
	_recorder.output_dir = OUTPUT_DIR
	add_child_autofree(_recorder)
	_clean(OUTPUT_DIR)


func after_each() -> void:
	_clean(OUTPUT_DIR)


func _clean(root: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		return
	for folder: String in DirAccess.get_directories_at(root):
		for file: String in DirAccess.get_files_at(root.path_join(folder)):
			DirAccess.remove_absolute(root.path_join(folder).path_join(file))
		DirAccess.remove_absolute(root.path_join(folder))


func test_slug_keeps_letters_and_digits_and_joins_runs_with_one_dash() -> void:
	assert_eq(IssueReport.slug("Boss clips -- the WALL!"), "boss-clips-the-wall")
	assert_eq(IssueReport.slug("!!!"), IssueReport.EMPTY_SLUG)


func test_slug_is_cut_to_the_maximum_length() -> void:
	assert_lte(IssueReport.slug("a".repeat(100)).length(), IssueReport.MAX_SLUG)


func test_folder_name_has_the_padded_id_and_the_slug() -> void:
	assert_eq(IssueReport.folder_name(7, "Hit stuck"), "0007-hit-stuck")


func test_next_id_follows_the_highest_prefix() -> void:
	assert_eq(IssueReport.next_id(PackedStringArray()), 1)
	assert_eq(IssueReport.next_id(PackedStringArray(["0001-a", "0004-b", "notes", ".gdignore"])), 5)


func test_build_with_nothing_gives_empty_groups() -> void:
	var report: Dictionary = IssueReport.build({IssueReport.KEY_NOTE: "x"})
	assert_eq(report[IssueReport.KEY_NOTE], "x")
	assert_true((report[IssueReport.KEY_PLAYER] as Dictionary).is_empty())
	assert_true((report[IssueReport.KEY_BOSS] as Dictionary).is_empty())
	assert_true((report[IssueReport.KEY_ENEMIES] as Array).is_empty())
	assert_eq(report[IssueReport.KEY_TIME_SCALE], 1.0)


func test_record_writes_a_numbered_folder_with_the_note_and_the_log() -> void:
	var first: String = _recorder.record("first bug", null, PackedStringArray(["god"]))
	var second: String = _recorder.record("second bug", null, PackedStringArray())
	assert_true(first.ends_with("0001-first-bug"))
	assert_true(second.ends_with("0002-second-bug"))
	var text: String = FileAccess.get_file_as_string(first.path_join(IssueRecorder.REPORT_FILE))
	var report: Dictionary = JSON.parse_string(text)
	assert_eq(report[IssueReport.KEY_NOTE], "first bug")
	assert_eq(report[IssueReport.KEY_CONSOLE], ["god"])
	assert_true(report.has(IssueReport.KEY_LOG))


func test_list_shows_each_saved_note() -> void:
	_recorder.record("hit stuck", null, PackedStringArray())
	var lines: PackedStringArray = _recorder.list()
	assert_eq(lines.size(), 2)
	assert_string_contains(lines[1], "hit stuck")
