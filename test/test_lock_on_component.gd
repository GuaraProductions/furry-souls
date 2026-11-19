extends GutBaseTest

var _lock: LockOnComponent


func before_each() -> void:
	_lock = LockOnComponent.new()
	add_child_autofree(_lock)
	watch_signals(_lock)


func _marker(pos: Vector3, lockable: bool = false) -> Node3D:
	var node: Node3D = Node3D.new()
	add_child_autofree(node)
	node.global_position = pos
	if lockable:
		node.add_to_group(Groups.LOCKABLE)
	return node


func _list(items: Array[Node3D]) -> Array[Node3D]:
	return items


func test_choose_nearest_to_center() -> void:
	var center: Node3D = _marker(Vector3(0, 0, -5))
	var side: Node3D = _marker(Vector3(3, 0, -5))
	var result: Node3D = LockOnComponent.choose_target(Vector3.ZERO, Vector3.FORWARD, _list([side, center]), 15.0)
	assert_eq(result, center)


func test_choose_ignores_out_of_range() -> void:
	var far: Node3D = _marker(Vector3(0, 0, -30))
	assert_null(LockOnComponent.choose_target(Vector3.ZERO, Vector3.FORWARD, _list([far]), 15.0))


func test_choose_ignores_behind() -> void:
	var behind: Node3D = _marker(Vector3(0, 0, 5))
	assert_null(LockOnComponent.choose_target(Vector3.ZERO, Vector3.FORWARD, _list([behind]), 15.0))


func test_choose_empty_is_null() -> void:
	assert_null(LockOnComponent.choose_target(Vector3.ZERO, Vector3.FORWARD, _list([]), 15.0))


func test_next_right() -> void:
	var cur: Node3D = _marker(Vector3(0, 0, -5))
	var right_near: Node3D = _marker(Vector3(2, 0, -5))
	var right_far: Node3D = _marker(Vector3(5, 0, -5))
	var left: Node3D = _marker(Vector3(-2, 0, -5))
	var result: Node3D = LockOnComponent.next_target(cur, Vector3.ZERO, Vector3.FORWARD, _list([cur, right_far, right_near, left]), 15.0, 1)
	assert_eq(result, right_near)


func test_next_left() -> void:
	var cur: Node3D = _marker(Vector3(0, 0, -5))
	var right: Node3D = _marker(Vector3(2, 0, -5))
	var left_near: Node3D = _marker(Vector3(-2, 0, -5))
	var left_far: Node3D = _marker(Vector3(-5, 0, -5))
	var result: Node3D = LockOnComponent.next_target(cur, Vector3.ZERO, Vector3.FORWARD, _list([cur, right, left_far, left_near]), 15.0, -1)
	assert_eq(result, left_near)


func test_next_does_not_wrap() -> void:
	var cur: Node3D = _marker(Vector3(5, 0, -5))
	var left: Node3D = _marker(Vector3(-2, 0, -5))
	var result: Node3D = LockOnComponent.next_target(cur, Vector3.ZERO, Vector3.FORWARD, _list([cur, left]), 15.0, 1)
	assert_eq(result, cur)


func test_toggle_locks_and_releases() -> void:
	var enemy: Node3D = _marker(Vector3(0, 0, -5), true)
	_lock.toggle(Vector3.ZERO, Vector3.FORWARD)
	assert_eq(_lock.target, enemy)
	assert_signal_emit_count(_lock, "target_changed", 1)
	_lock.toggle(Vector3.ZERO, Vector3.FORWARD)
	assert_null(_lock.target)
	assert_signal_emit_count(_lock, "target_changed", 2)


func test_update_releases_beyond_break_range() -> void:
	var enemy: Node3D = _marker(Vector3(0, 0, -5), true)
	_lock.toggle(Vector3.ZERO, Vector3.FORWARD)
	_lock.update(Vector3.ZERO)
	assert_eq(_lock.target, enemy)
	_lock.update(Vector3(0, 0, 20.0))
	assert_null(_lock.target)


func test_update_releases_freed_target_with_signal() -> void:
	var enemy: Node3D = Node3D.new()
	add_child(enemy)
	enemy.add_to_group(Groups.LOCKABLE)
	enemy.global_position = Vector3(0, 0, -5)
	_lock.toggle(Vector3.ZERO, Vector3.FORWARD)
	enemy.free()
	_lock.update(Vector3.ZERO)
	assert_false(is_instance_valid(_lock.target))
	assert_null(_lock.target)
	assert_signal_emit_count(_lock, "target_changed", 2)
	assert_signal_emitted_with_parameters(_lock, "target_changed", [null])


func test_update_releases_when_target_leaves_group() -> void:
	var enemy: Node3D = _marker(Vector3(0, 0, -5), true)
	_lock.toggle(Vector3.ZERO, Vector3.FORWARD)
	enemy.remove_from_group(Groups.LOCKABLE)
	_lock.update(Vector3.ZERO)
	assert_null(_lock.target)
