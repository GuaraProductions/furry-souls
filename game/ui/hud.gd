# gdlint:ignore-file:file-length
class_name Hud
extends Control
## In-game HUD: health, stamina, flask and the lock-on marker.
## Reads `player_stats` and listens to `changed`. Processes only while it animates.

#region Constants & Signals
const BAR_COLOR_FLASK_FULL: Color = Color(1.0, 1.0, 1.0, 1.0)
const BAR_COLOR_FLASK_EMPTY: Color = Color(1.0, 1.0, 1.0, 0.3)
#endregion

#region Exports
@export var player_stats: CharacterStats

@export_group("Bars")
## Bar width in pixels for each point of the maximum value.
@export_range(0.5, 10.0, 0.1) var health_pixels_per_point: float = 3.0
@export_range(0.5, 10.0, 0.1) var stamina_pixels_per_point: float = 3.0
@export_range(4.0, 60.0, 1.0) var health_bar_height: float = 18.0
@export_range(2.0, 40.0, 1.0) var stamina_bar_height: float = 10.0

@export_group("Damage chunk")
## Seconds the yellow chunk waits before it shrinks.
@export_range(0.0, 3.0, 0.05) var loss_hold_time: float = 0.6
## Points per second the yellow chunk shrinks.
@export_range(1.0, 1000.0, 1.0) var loss_shrink_rate: float = 120.0
#endregion

#region State
var _loss_value: float = 0.0
var _loss_hold_left: float = 0.0
var _last_health: float = 0.0
var _lock_target: Node3D = null
var _encounter: BossEncounter = null
var _boss_stats: CharacterStats = null
var _boss_loss_value: float = 0.0
var _boss_loss_hold_left: float = 0.0
var _boss_last_health: float = 0.0

@onready var _health_back: Control = %HealthBack
@onready var _health_loss: TextureProgressBar = %HealthLoss
@onready var _health_fill: TextureProgressBar = %HealthFill
@onready var _stamina_back: Control = %StaminaBack
@onready var _stamina_fill: TextureProgressBar = %StaminaFill
@onready var _flask_icon: Control = %FlaskIcon
@onready var _flask_count: Label = %FlaskCount
@onready var _lock_marker: Control = %LockMarker
@onready var _boss_bar: Control = %BossBar
@onready var _boss_name: Label = %BossName
@onready var _boss_loss: TextureProgressBar = %BossLoss
@onready var _boss_fill: TextureProgressBar = %BossFill
#endregion


#region Lifecycle
func _ready() -> void:
	_lock_marker.visible = false
	_boss_bar.visible = false
	set_process(false)
	if player_stats == null:
		push_warning("Hud: player_stats is not set.")
		return
	_loss_value = player_stats.health
	_last_health = player_stats.health
	player_stats.changed.connect(_on_player_stats_changed)
	_refresh()


func _process(delta: float) -> void:
	if _boss_bar.visible and _boss_loss_value > _boss_health_value():
		if _boss_loss_hold_left > 0.0:
			_boss_loss_hold_left -= delta
		else:
			_boss_loss_value = maxf(_boss_health_value(), _boss_loss_value - loss_shrink_rate * delta)
		_update_boss_bar()
	if _loss_value > _health_value():
		if _loss_hold_left > 0.0:
			_loss_hold_left -= delta
		else:
			_loss_value = maxf(_health_value(), _loss_value - loss_shrink_rate * delta)
		_update_health_bar()
	if _lock_target != null:
		_update_lock_marker()
	_update_processing()
#endregion


#region Public API
## Shows a dot over the target. `null` hides the dot.
func set_lock_target(target: Node3D) -> void:
	_lock_target = target
	if target == null:
		_lock_marker.visible = false
		_update_processing()
		return
	_update_lock_marker()
	set_process(true)


## Binds the boss bar to a fight and the boss stats. `null` unbinds and hides it.
func bind_boss(encounter: BossEncounter, stats: CharacterStats) -> void:
	_unbind_boss()
	if encounter == null or stats == null:
		return
	_encounter = encounter
	_boss_stats = stats
	_boss_name.text = encounter.boss_name
	encounter.started.connect(_on_encounter_started)
	encounter.defeated.connect(_on_encounter_ended)
	encounter.reset_done.connect(_on_encounter_ended)
	if encounter.is_active():
		_show_boss_bar()
#endregion


#region Helpers
func _unbind_boss() -> void:
	if _encounter != null:
		_encounter.started.disconnect(_on_encounter_started)
		_encounter.defeated.disconnect(_on_encounter_ended)
		_encounter.reset_done.disconnect(_on_encounter_ended)
	_hide_boss_bar()
	_encounter = null
	_boss_stats = null


func _show_boss_bar() -> void:
	_boss_loss_value = _boss_stats.health
	_boss_last_health = _boss_stats.health
	_boss_loss_hold_left = 0.0
	_update_boss_bar()
	_boss_bar.visible = true
	if not _boss_stats.changed.is_connected(_on_boss_stats_changed):
		_boss_stats.changed.connect(_on_boss_stats_changed)


func _hide_boss_bar() -> void:
	_boss_bar.visible = false
	if _boss_stats != null and _boss_stats.changed.is_connected(_on_boss_stats_changed):
		_boss_stats.changed.disconnect(_on_boss_stats_changed)
	_update_processing()


func _boss_health_value() -> float:
	return _boss_stats.health if _boss_stats != null else 0.0


func _update_boss_bar() -> void:
	_boss_fill.max_value = _boss_stats.max_health
	_boss_fill.value = _boss_stats.health
	_boss_loss.max_value = _boss_stats.max_health
	_boss_loss.value = maxf(_boss_loss_value, _boss_stats.health)


func _health_value() -> float:
	return player_stats.health if player_stats != null else 0.0


func _refresh() -> void:
	_update_health_bar()
	_update_stamina_bar()
	_flask_count.text = str(player_stats.flask_charges)
	_flask_icon.modulate = BAR_COLOR_FLASK_FULL if player_stats.flask_charges > 0 else BAR_COLOR_FLASK_EMPTY


func _update_health_bar() -> void:
	var width: float = player_stats.max_health * health_pixels_per_point
	_health_back.custom_minimum_size = Vector2(width, health_bar_height)
	_health_back.size = Vector2(width, health_bar_height)
	_health_fill.max_value = player_stats.max_health
	_health_fill.value = player_stats.health
	_health_loss.max_value = player_stats.max_health
	_health_loss.value = maxf(_loss_value, player_stats.health)


func _update_stamina_bar() -> void:
	var width: float = player_stats.max_stamina * stamina_pixels_per_point
	_stamina_back.custom_minimum_size = Vector2(width, stamina_bar_height)
	_stamina_back.size = Vector2(width, stamina_bar_height)
	_stamina_fill.max_value = player_stats.max_stamina
	_stamina_fill.value = player_stats.stamina


func _update_lock_marker() -> void:
	if not is_instance_valid(_lock_target):
		_lock_target = null
		_lock_marker.visible = false
		_update_processing()
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(_lock_target.global_position):
		_lock_marker.visible = false
		return
	var screen_position: Vector2 = camera.unproject_position(_lock_target.global_position)
	_lock_marker.position = screen_position - _lock_marker.size * 0.5
	_lock_marker.visible = true


func _update_processing() -> void:
	var boss_losing: bool = _boss_bar.visible and _boss_loss_value > _boss_health_value()
	set_process(_lock_target != null or _loss_value > _health_value() or boss_losing)
#endregion


#region Signal Handlers
func _on_player_stats_changed() -> void:
	var health: float = player_stats.health
	if health < _last_health:
		# Damage: the chunk keeps the old value and the wait restarts.
		_loss_value = maxf(_loss_value, _last_health)
		_loss_hold_left = loss_hold_time
	elif health >= _loss_value:
		_loss_value = health
	_last_health = health
	_refresh()
	_update_processing()


func _on_encounter_started() -> void:
	_show_boss_bar()


func _on_encounter_ended() -> void:
	_hide_boss_bar()


func _on_boss_stats_changed() -> void:
	var health: float = _boss_stats.health
	if health < _boss_last_health:
		_boss_loss_value = maxf(_boss_loss_value, _boss_last_health)
		_boss_loss_hold_left = loss_hold_time
	elif health >= _boss_loss_value:
		_boss_loss_value = health
	_boss_last_health = health
	_update_boss_bar()
	_update_processing()
#endregion
