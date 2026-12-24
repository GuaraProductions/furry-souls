extends GutBaseTest

const ENCOUNTER_UID: String = "uid://b2bnc0unt3r4m"

var _enc: BossEncounter


func before_each() -> void:
	_enc = BossEncounter.new()
	watch_signals(_enc)


func test_starts_inactive() -> void:
	assert_false(_enc.is_active())
	assert_false(_enc.is_defeated())


func test_start_activates_once() -> void:
	_enc.start()
	_enc.start()
	assert_true(_enc.is_active())
	assert_signal_emit_count(_enc, "started", 1)


func test_defeat_needs_an_active_fight() -> void:
	_enc.defeat()
	assert_false(_enc.is_defeated())
	assert_signal_not_emitted(_enc, "defeated")


func test_defeat_ends_the_fight() -> void:
	_enc.start()
	_enc.defeat()
	assert_true(_enc.is_defeated())
	assert_false(_enc.is_active())
	assert_signal_emit_count(_enc, "defeated", 1)


func test_reset_returns_an_active_fight_to_inactive() -> void:
	_enc.start()
	_enc.reset()
	assert_false(_enc.is_active())
	assert_signal_emit_count(_enc, "reset_done", 1)


func test_reset_keeps_a_defeated_boss_dead() -> void:
	_enc.start()
	_enc.defeat()
	_enc.reset()
	assert_true(_enc.is_defeated())
	assert_signal_not_emitted(_enc, "reset_done")


func test_start_after_defeat_does_nothing() -> void:
	_enc.start()
	_enc.defeat()
	_enc.start()
	assert_true(_enc.is_defeated())
	assert_signal_emit_count(_enc, "started", 1)


func test_new_game_brings_a_defeated_boss_back() -> void:
	_enc.start()
	_enc.defeat()
	_enc.start_new_game()
	assert_false(_enc.is_defeated())
	_enc.start()
	assert_true(_enc.is_active())


func test_tres_loads() -> void:
	var enc: BossEncounter = load(ENCOUNTER_UID) as BossEncounter
	assert_not_null(enc)
	assert_ne(enc.boss_name, "")
