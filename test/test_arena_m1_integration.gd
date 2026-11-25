extends GutBaseTest
## Integration of the M1 arena with real physics and real animations.
## Main loads the arena and owns the HUD and the death screen.

const MAIN_UID: String = "uid://be1f15kqh04gp"

var _main: Main
var _arena: ArenaM1


func before_each() -> void:
	_main = (load(MAIN_UID) as PackedScene).instantiate() as Main
	add_child_autofree(_main)
	_arena = _main.level
	await wait_physics_frames(2)


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _player() -> Player:
	return _arena.get_node("%Player") as Player


func _enemy(index: int) -> EnemyBasic:
	return _arena.get_node("EnemyBasic%d" % index) as EnemyBasic


func test_everyone_stands_on_the_floor() -> void:
	await wait_seconds(1.0)
	assert_true(_player().is_on_floor(), "player on floor")
	assert_almost_eq(_player().global_position.y, 0.0, 0.2)
	assert_true(_enemy(1).is_on_floor(), "enemy 1 on floor")


func test_enemies_have_separate_health() -> void:
	var first: HealthComponent = _enemy(1).get_node("%Health")
	var second: HealthComponent = _enemy(2).get_node("%Health")
	assert_ne(first.stats, second.stats)


func test_enemies_wait_while_player_is_at_spawn() -> void:
	await wait_seconds(1.0)
	assert_eq(_enemy(1).get_node("%StateMachine").current_name(), EnemyBasicStates.IDLE)


func test_enemy_walks_up_and_hits_the_player() -> void:
	var player: Player = _player()
	_enemy(2).global_position = Vector3(12, 0, -12)
	player.global_position = Vector3(-2, 0, 3)
	var start_health: float = player.stats.health
	await wait_seconds(4.0)
	assert_true(player.stats.health < start_health, "player took real damage")


func test_player_light_attack_hits_a_close_enemy() -> void:
	var player: Player = _player()
	var enemy: EnemyBasic = _enemy(1)
	_enemy(2).global_position = Vector3(12, 0, 12)
	player.global_position = enemy.global_position + Vector3(0, 0, 1.4)
	player.look_at(enemy.global_position, Vector3.UP)
	var start_health: float = enemy.stats.health
	await wait_physics_frames(2)
	var press: InputEventAction = InputEventAction.new()
	press.action = player.controls.attack_light
	press.pressed = true
	Input.parse_input_event(press)
	await wait_seconds(1.0)
	assert_true(enemy.stats.health < start_health, "enemy took real damage")


func test_death_starts_screen_and_reset_restores() -> void:
	var player: Player = _player()
	player.global_position = Vector3(5, 0, 5)
	var health: HealthComponent = player.get_node("%Health")
	health.take_damage(10000.0)
	await wait_physics_frames(2)
	var death: DeathScreen = _main.get_node("%DeathScreen")
	assert_true(death.is_playing(), "death screen plays")
	assert_false((_main.get_node("%Hud") as Hud).visible, "hud hidden")
	_arena.area_state.request_reset()
	await wait_physics_frames(2)
	assert_eq(player.stats.health, player.stats.max_health)
	assert_almost_eq(player.global_position.distance_to(Vector3(0, 0, 8)), 0.0, 0.3)
	assert_eq(player.state_machine.current_name(), PlayerStates.IDLE)
