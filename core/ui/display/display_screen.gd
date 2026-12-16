extends Node3D
class_name DisplayScreen

@export var board_path: NodePath = ^"../Board"
@export var screen_size: Vector2 = Vector2(4.0, 2.0)

@onready var _screen: MeshInstance3D = $Screen
@onready var _viewport: SubViewport = $SubViewport
@onready var _menu: DisplayMenu = $SubViewport/Menu
@onready var _diorama: DisplayDiorama = $SubViewport/World
@onready var _alarm_light: OmniLight3D = get_node_or_null("AlarmLight") as OmniLight3D

var _current_level: LevelData = null
var _spawned_enemies: int = 0
var _wave_number: int = 0
var _total_waves: int = 0
var _screen_material: StandardMaterial3D
var _screen_alarm_tween: Tween
var _light_alarm_tween: Tween

## Прив'язує текстуру SubViewport до екрана та слухає вибір рівня.
func _ready() -> void:
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_screen_material = StandardMaterial3D.new()
	_screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_screen_material.albedo_texture = _viewport.get_texture()
	_screen.material_override = _screen_material

	_menu.level_selected.connect(_on_level_selected)
	_menu.next_level_requested.connect(_on_next_level_requested)
	_menu.restart_requested.connect(_on_restart_requested)
	_menu.main_menu_requested.connect(_on_main_menu_requested)

	var board := _get_board()
	if board:
		board.enemy_spawned.connect(_on_enemy_spawned)
		board.wave_started.connect(_on_wave_started)
		board.level_completed.connect(_on_level_completed)
		board.level_failed.connect(_on_level_failed)

	if Globals.pending_level != null:
		var level := Globals.pending_level
		Globals.pending_level = null
		_on_level_selected(level)

## Передає позицію вказівника в UI для підсвічування кнопки.
func hover_at(world_position: Vector3) -> void:
	var position := _world_to_viewport(world_position)
	_push_motion(position)

## Імітує клік лівою кнопкою мишки у точці світу на екрані.
func press_at(world_position: Vector3) -> void:
	var position := _world_to_viewport(world_position)
	_push_motion(position)
	_push_button(position, true)
	_push_button(position, false)

## Запускає вибраний рівень на дошці та показує статус на екрані.
func _on_level_selected(level: LevelData) -> void:
	var board := _get_board()
	if board == null:
		printerr("DisplayScreen: не знайдено дошку за шляхом ", board_path)
		return

	_current_level = level
	_spawned_enemies = 0
	_wave_number = 0
	_total_waves = level.total_waves
	_diorama.set_night(level.is_night)
	_set_alarm(false)
	board.start_level(level)
	_menu.show_started(level)
	_menu.update_level_progress(_wave_number, _total_waves, _spawned_enemies)

## Оновлює лічильник ворогів на екрані після кожного спавну.
func _on_enemy_spawned(_enemy: EnemyBase) -> void:
	_spawned_enemies += 1
	_menu.update_level_progress(_wave_number, _total_waves, _spawned_enemies)

## Оновлює номер хвилі на екрані.
func _on_wave_started(wave_number: int, _is_flag_wave: bool) -> void:
	_wave_number = wave_number
	_menu.update_level_progress(_wave_number, _total_waves, _spawned_enemies)

## Показує екран перемоги з кнопкою переходу на наступний рівень.
func _on_level_completed() -> void:
	var level := _current_level if _current_level else Globals.current_level
	_set_alarm(false)
	_menu.show_victory(level, level.next_level if level else null)

## Запускає наступний рівень після перемоги.
func _on_next_level_requested() -> void:
	if _current_level == null or _current_level.next_level == null:
		return

	Globals.pending_level = _current_level.next_level
	get_tree().reload_current_scene()

## Показує екран програшу та вмикає червоне світіння дисплея.
func _on_level_failed() -> void:
	var level := _current_level if _current_level else Globals.current_level
	_set_alarm(true)
	_menu.show_defeat(level)

## Перезапускає поточний рівень після перезавантаження сцени.
func _on_restart_requested() -> void:
	var level := _current_level if _current_level else Globals.current_level
	if level == null:
		_menu.show_play()
		return

	Globals.pending_level = level
	get_tree().reload_current_scene()

## Повертає до головного меню, скидаючи активний рівень.
func _on_main_menu_requested() -> void:
	Globals.current_level = null
	Globals.pending_level = null
	_current_level = null
	get_tree().reload_current_scene()

## Вмикає або вимикає пульсуюче червоне підсвічування екрана.
func _set_alarm(enabled: bool) -> void:
	if _screen_alarm_tween and _screen_alarm_tween.is_valid():
		_screen_alarm_tween.kill()
	if _light_alarm_tween and _light_alarm_tween.is_valid():
		_light_alarm_tween.kill()

	if _screen_material:
		_screen_material.albedo_color = Color.WHITE
	if _alarm_light:
		_alarm_light.light_energy = 0.0
		_alarm_light.visible = false

	if not enabled:
		return

	if _screen_material:
		_screen_alarm_tween = create_tween().set_loops()
		_screen_alarm_tween.tween_property(
			_screen_material,
			"albedo_color",
			Color(1.0, 0.58, 0.5),
			0.55
		)
		_screen_alarm_tween.tween_property(
			_screen_material,
			"albedo_color",
			Color(1.0, 0.92, 0.87),
			0.55
		)

	if _alarm_light:
		_alarm_light.visible = true
		_alarm_light.light_energy = 1.4
		_light_alarm_tween = create_tween().set_loops()
		_light_alarm_tween.tween_property(_alarm_light, "light_energy", 2.6, 0.55)
		_light_alarm_tween.tween_property(_alarm_light, "light_energy", 1.4, 0.55)

## Повертає дошку, до якої прив'язаний дисплей.
func _get_board() -> GameBoard:
	return get_node_or_null(board_path) as GameBoard

## Переводить світову точку екрана в координати SubViewport.
func _world_to_viewport(world_position: Vector3) -> Vector2:
	var local := global_transform.affine_inverse() * world_position
	var uv := Vector2(
		local.x / screen_size.x + 0.5,
		0.5 - local.y / screen_size.y
	)
	return uv * Vector2(_viewport.size)

## Надсилає подію руху мишки у SubViewport.
func _push_motion(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	_viewport.push_input(event, true)

## Надсилає натискання або відпускання лівої кнопки мишки.
func _push_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.global_position = position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_viewport.push_input(event, true)
