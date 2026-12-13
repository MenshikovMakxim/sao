extends Node3D
class_name DisplayScreen

@export var board_path: NodePath = ^"../Board"
@export var screen_size: Vector2 = Vector2(4.0, 2.0)

@onready var _screen: MeshInstance3D = $Screen
@onready var _viewport: SubViewport = $SubViewport
@onready var _menu: DisplayMenu = $SubViewport/Menu

## Прив'язує текстуру SubViewport до екрана та слухає вибір рівня.
func _ready() -> void:
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.albedo_texture = _viewport.get_texture()
	_screen.material_override = material

	_menu.level_selected.connect(_on_level_selected)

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
	var board := get_node_or_null(board_path) as GameBoard
	if board == null:
		printerr("DisplayScreen: не знайдено дошку за шляхом ", board_path)
		return

	board.start_level(level)
	_menu.show_started(level)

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
