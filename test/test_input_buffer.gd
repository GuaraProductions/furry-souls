extends GutBaseTest

const ACTION: StringName = &"attack_light"
const MAX_AGE: float = 0.3


func test_consume_returns_recent_action() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	buffer.push(ACTION, 1.0)
	assert_eq(buffer.consume(1.25, MAX_AGE), ACTION)


func test_consume_ignores_old_action() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	buffer.push(ACTION, 1.0)
	assert_eq(buffer.consume(1.35, MAX_AGE), &"")


func test_consume_works_once() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	buffer.push(ACTION, 1.0)
	assert_eq(buffer.consume(1.1, MAX_AGE), ACTION)
	assert_eq(buffer.consume(1.1, MAX_AGE), &"")


func test_push_replaces_the_last_action() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	buffer.push(ACTION, 1.0)
	buffer.push(&"use_flask", 1.1)
	assert_eq(buffer.consume(1.2, MAX_AGE), &"use_flask")


func test_clear_empties_the_buffer() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	buffer.push(ACTION, 1.0)
	buffer.clear()
	assert_eq(buffer.consume(1.0, MAX_AGE), &"")
