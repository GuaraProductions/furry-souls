extends GutBaseTest

const PLAYER_SCENE: PackedScene = preload("uid://bxgqkkryaqyqx")


func test_player_attack_moves_only_during_move_portion() -> void:
	var player: Player = PLAYER_SCENE.instantiate()
	player.stats = CharacterStats.new()
	player.controls = PlayerControls.new()
	player.area_state = AreaState.new()
	add_child_autofree(player)
	var model: CharacterModel = double(CharacterModel).new()
	stub(model, "animation_length").to_return(1.0)
	var attack: PlayerAttack = PlayerAttack.new()
	attack.data = AttackData.new()
	attack.data.animation = AnimNames.ATTACK_LIGHT_1
	attack.data.move_distance = 1.0
	attack.move_portion = 0.5
	add_child_autofree(attack)
	attack.begin(player, model)
	player.velocity = Vector3.ZERO
	attack.physics_update(player, 0.2)
	assert_lt(player.velocity.z, 0.0)
	player.velocity = Vector3.ZERO
	attack.physics_update(player, 0.4)
	assert_eq(player.velocity.z, 0.0)
	model.free()


func test_player_leap_attack_launches_on_takeoff_and_lands_on_aoe() -> void:
	var player: Player = double(Player).new()
	var aoe: Hitbox = double(Hitbox).new()
	player.aoe_hitbox = aoe
	stub(player, "has_lock").to_return(false)
	var model: CharacterModel = double(CharacterModel).new()
	stub(model, "animation_length").to_return(1.5)
	stub(model, "event_time").when_passed(
		AnimNames.ATTACK_SPRINT_HEAVY, AnimationEvents.METHOD_TAKEOFF
	).to_return(0.25)
	stub(model, "event_time").when_passed(
		AnimNames.ATTACK_SPRINT_HEAVY, AnimationEvents.METHOD_AOE_ON
	).to_return(0.80)
	var leap: PlayerLeapAttack = PlayerLeapAttack.new()
	leap.data = AttackData.new()
	leap.data.animation = AnimNames.ATTACK_SPRINT_HEAVY
	leap.data.move_distance = 4.0
	leap.data.leap_height = 2.0
	add_child_autofree(leap)
	leap.begin(player, model)
	leap.on_took_off(player, model)
	assert_called(player, "launch")
	leap.on_aoe_enabled(player)
	assert_called(player, "land")
	assert_called(aoe, "activate")
	aoe.free()
	model.free()
	player.free()
