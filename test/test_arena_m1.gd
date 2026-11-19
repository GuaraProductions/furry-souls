extends GutBaseTest

const ARENA_SCENE: String = "uid://ex3qmvrwbdqy"


func test_spawns_exist_and_are_apart() -> void:
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	add_child_autofree(arena)
	var player: Node3D = arena.get_node("%PlayerSpawn")
	var e1: Node3D = arena.get_node("%EnemySpawn1")
	var e2: Node3D = arena.get_node("%EnemySpawn2")
	assert_true(player is RespawnPoint)
	assert_not_null(e1)
	assert_not_null(e2)
	for e: Node3D in [e1, e2]:
		var d: float = player.global_position.distance_to(e.global_position)
		assert_between(d, 8.0, 12.0)
