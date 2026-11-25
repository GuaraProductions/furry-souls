extends GutBaseTest

const KILL_ZONE_SCENE: String = "uid://d1k7zqm4w8n2r"

var _zone: KillZone


func before_each() -> void:
	_zone = (load(KILL_ZONE_SCENE) as PackedScene).instantiate() as KillZone
	_zone.size = Vector3(20.0, 2.0, 20.0)
	add_child_autofree(_zone)


func _body(layer: int) -> CharacterBody3D:
	var body: CharacterBody3D = CharacterBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.5
	shape.shape = sphere
	body.add_child(shape)
	body.collision_layer = layer
	body.collision_mask = 0
	add_child_autofree(body)
	return body


func test_scans_player_and_enemy_bodies_only() -> void:
	assert_eq(_zone.collision_mask, PhysicsLayers.PLAYER_BODY | PhysicsLayers.ENEMY_BODY)
	assert_eq(_zone.collision_layer, 0)


func test_shape_uses_size() -> void:
	var shape: CollisionShape3D = _zone.get_node("%Shape")
	assert_eq((shape.shape as BoxShape3D).size, Vector3(20.0, 2.0, 20.0))


func test_body_fell_emits_for_player_body() -> void:
	watch_signals(_zone)
	var body: CharacterBody3D = _body(PhysicsLayers.PLAYER_BODY)
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(_zone, "body_fell", [body])


func test_body_fell_emits_for_enemy_body() -> void:
	watch_signals(_zone)
	var body: CharacterBody3D = _body(PhysicsLayers.ENEMY_BODY)
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(_zone, "body_fell", [body])


func test_world_body_is_ignored() -> void:
	watch_signals(_zone)
	_body(PhysicsLayers.WORLD)
	await wait_physics_frames(3)
	assert_signal_not_emitted(_zone, "body_fell")
