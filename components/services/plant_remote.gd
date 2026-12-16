extends Node3D
class_name PlantRemote

const TARGET_MODEL_HEIGHT := 0.36
const BAR_WIDTH := 220.0
const LASER_MAX_LENGTH := 4.5
const LASER_MIN_LENGTH := 0.15
const LASER_START_OFFSET := -0.024
const LASER_HEIGHT_OFFSET := 0.052

@export var planter_path: NodePath = ^"../Planter"
@export var spin_speed: float = 0.55

@onready var _planter: PlanterComponent = get_node_or_null(planter_path) as PlanterComponent
@onready var _screen: MeshInstance3D = $Screen
@onready var _laser: MeshInstance3D = $Laser
@onready var _viewport: SubViewport = $SubViewport
@onready var _model_root: Node3D = $SubViewport/World/ModelRoot

var _shown_plant_id: String = ""
var _model: Node3D
var _cooldown_overlay: Control
var _cooldown_label: Label
var _cooldown_bar_fill: ColorRect

## Підключає екран пульта до SubViewport і стежить за вибраною рослиною.
func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.albedo_texture = _viewport.get_texture()
	_screen.material_override = material

	_build_ui()
	_cooldown_overlay.hide()

	if _planter == null:
		_laser.hide()
		printerr("PlantRemote: не знайдено PlanterComponent за шляхом ", planter_path)
		return

	_planter.selected_plant_changed.connect(_on_selected_plant_changed)
	_refresh_plant()
	_update_cooldown_display()

## Обертає модель рослини, оновлює таймер і лазер.
func _process(delta: float) -> void:
	if _model and _model_root.visible:
		_model_root.rotate_y(delta * spin_speed)

	if _planter == null:
		return

	if _planter.selected_plant_id != _shown_plant_id:
		_refresh_plant()

	_update_laser()
	_update_cooldown_display()

## Перебудовує модель на екрані після зміни вибраної рослини.
func _on_selected_plant_changed(_plant_id: String) -> void:
	_refresh_plant()

## Завантажує модель вибраної рослини та вписує її в екран.
func _refresh_plant() -> void:
	if _planter == null:
		return

	_shown_plant_id = _planter.selected_plant_id

	if _model:
		_model.queue_free()
		_model = null

	_model_root.rotation = Vector3.ZERO

	var plant_data := Globals.get_plant(_shown_plant_id)
	if plant_data == null or plant_data.visual_model == null:
		return

	_model = plant_data.visual_model.instantiate() as Node3D
	_model_root.add_child(_model)

	var bounds := _get_bounds_in_space(_model, _model_root)
	if bounds.size.y > 0.001:
		_model.scale *= TARGET_MODEL_HEIGHT / bounds.size.y

	bounds = _get_bounds_in_space(_model, _model_root)
	_model.position -= bounds.get_center()
	_model.position.y += 0.02

	_play_looping_animation(_model)

## Створює повноекранний таймер перезарядки на екрані пульта.
func _build_ui() -> void:
	var ui := Control.new()
	ui.name = "UI"
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(ui)

	_cooldown_overlay = Control.new()
	_cooldown_overlay.name = "CooldownOverlay"
	_cooldown_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cooldown_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_cooldown_overlay)

	var background := ColorRect.new()
	background.color = Color(0.006, 0.022, 0.013, 0.97)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cooldown_overlay.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_overlay.add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -2)
	center.add_child(box)

	var header := Label.new()
	header.text = "ПЕРЕЗАРЯДКА"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 15)
	header.add_theme_color_override("font_color", Color(0.95, 0.72, 0.3))
	header.add_theme_color_override("font_outline_color", Color(0.01, 0.035, 0.018))
	header.add_theme_constant_override("outline_size", 4)
	box.add_child(header)

	var timer_row := HBoxContainer.new()
	timer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_row.add_theme_constant_override("separation", 3)
	box.add_child(timer_row)

	_cooldown_label = Label.new()
	_cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cooldown_label.add_theme_font_size_override("font_size", 56)
	_cooldown_label.add_theme_color_override("font_color", Color(0.96, 0.98, 0.9))
	_cooldown_label.add_theme_color_override("font_outline_color", Color(0.01, 0.035, 0.018))
	_cooldown_label.add_theme_constant_override("outline_size", 7)
	timer_row.add_child(_cooldown_label)

	var unit := Label.new()
	unit.text = "с"
	unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unit.add_theme_font_size_override("font_size", 22)
	unit.add_theme_color_override("font_color", Color(0.95, 0.72, 0.3))
	unit.add_theme_color_override("font_outline_color", Color(0.01, 0.035, 0.018))
	unit.add_theme_constant_override("outline_size", 5)
	timer_row.add_child(unit)

	var bar_back := ColorRect.new()
	bar_back.color = Color(0.02, 0.06, 0.035, 0.95)
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bar_back.position = Vector2(18.0, 113.0)
	bar_back.size = Vector2(BAR_WIDTH, 6.0)
	_cooldown_overlay.add_child(bar_back)

	_cooldown_bar_fill = ColorRect.new()
	_cooldown_bar_fill.color = Color(0.58, 0.92, 0.24)
	_cooldown_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_bar_fill.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_cooldown_bar_fill.position = Vector2(18.0, 113.0)
	_cooldown_bar_fill.size = Vector2(BAR_WIDTH, 6.0)
	_cooldown_overlay.add_child(_cooldown_bar_fill)

## Показує повноекранний таймер під час перезарядки та модель у стані готовності.
func _update_cooldown_display() -> void:
	var cooling := _planter.is_on_cooldown()
	_cooldown_overlay.visible = cooling
	_model_root.visible = not cooling

	if not cooling:
		return

	var ratio := _planter.get_cooldown_ratio()
	_cooldown_label.text = "%.1f" % _planter.get_cooldown_remaining()
	_cooldown_bar_fill.size = Vector2(BAR_WIDTH * ratio, 6.0)
	_cooldown_bar_fill.color = Color(1.0, 0.48, 0.15).lerp(Color(0.58, 0.92, 0.24), ratio)

## Оновлює довжину лазера до точки влучання променя.
func _update_laser() -> void:
	if _planter == null or _planter.raycast == null:
		_laser.hide()
		return

	var ray := _planter.raycast
	ray.force_raycast_update()
	var length := LASER_MAX_LENGTH

	if ray.is_colliding():
		var forward := -global_basis.z.normalized()
		var to_hit := ray.get_collision_point() - global_position
		var projected := to_hit.dot(forward)
		if projected > 0.0:
			length = clampf(projected, LASER_MIN_LENGTH, LASER_MAX_LENGTH)

	_laser.show()
	_laser.scale = Vector3(1.0, 1.0, length)
	_laser.position = Vector3(0.0, LASER_HEIGHT_OFFSET, LASER_START_OFFSET - length * 0.5)

## Обчислює межі всіх мешів моделі у просторі заданого вузла.
func _get_bounds_in_space(root: Node3D, space: Node3D) -> AABB:
	var result := AABB()
	var has_bounds := false
	var space_inverse := space.global_transform.affine_inverse()

	for mesh_instance in _find_mesh_instances(root):
		var local_transform := space_inverse * mesh_instance.global_transform
		var mesh_bounds: AABB = local_transform * mesh_instance.get_aabb()

		if has_bounds:
			result = result.merge(mesh_bounds)
		else:
			result = mesh_bounds
			has_bounds = true

	return result

## Рекурсивно збирає всі MeshInstance3D у моделі.
func _find_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)

	for child in node.get_children():
		result.append_array(_find_mesh_instances(child))

	return result

## Запускає циклічну анімацію Idle або першу доступну.
func _play_looping_animation(model: Node3D) -> void:
	var player := _find_animation_player(model)
	if player == null:
		return

	var names := player.get_animation_list()
	if names.is_empty():
		return

	var animation_name := "Idle"
	if not player.has_animation(animation_name):
		animation_name = names[0]

	var animation := player.get_animation(animation_name)
	if animation:
		animation.loop_mode = Animation.LOOP_LINEAR

	player.play(animation_name)

## Рекурсивно шукає AnimationPlayer у моделі.
func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer

	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found

	return null
