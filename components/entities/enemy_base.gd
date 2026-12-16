extends Node3D
class_name EnemyBase

signal reached_board_end(enemy: EnemyBase)

const MOVE_DIRECTION := Vector2i(-1, 0)
const WALK_ANIMATION := "Walk"
const DEATH_ANIMATIONS := ["Dead", "Death"]
const SINK_DURATION := 0.5
const SINK_DEPTH := 1.5
const HIT_FLASH_PEAK := 0.9
const HIT_FLASH_SECOND_PEAK := 0.55
const HIT_FLASH_OUT_DURATION := 0.06
const HIT_FLASH_IN_DURATION := 0.03
const HIT_FLASH_END_DURATION := 0.09
const HIT_PUNCH_SCALE := 1.12
const HIT_PUNCH_IN_DURATION := 0.05
const HIT_PUNCH_OUT_DURATION := 0.14
const LANE_CHANGE_MIN_DELAY_CELLS := 1
const LANE_CHANGE_MAX_DELAY_CELLS := 3

@onready var visual_slot: VisualSlot = $VisualSlot
@onready var health: HealthComponent = $HealthComponent
@onready var fallback_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")

var data: EnemyData
var world: EnemyWorldAPI
var cell: Vector2i = Vector2i(-1, -1)
var combat_layer: Types.CombatLayer = Types.CombatLayer.GROUND
var movement_locked: bool = false
var move_speed_multiplier: float = 1.0

var _behaviors: Array[EnemyBehavior] = []
var _target_cell: Vector2i = Vector2i(-1, -1)
var _target_position: Vector3
var _registered: bool = false
var _is_dying: bool = false
var _base_scale: Vector3 = Vector3.ONE
var _hit_flash_material: StandardMaterial3D
var _hit_flash_tween: Tween
var _hit_punch_tween: Tween
var _lane_changes_remaining: int = 0
var _lane_change_after_cells: int = 0
var _cells_travelled: int = 0

## Ініціалізує ворога даними, здоров'ям, моделлю, позицією та поведінками.
func initialize(p_data: EnemyData, p_world: EnemyWorldAPI, start_cell: Vector2i) -> void:
	data = p_data
	world = p_world
	cell = start_cell
	combat_layer = data.combat_layer
	_base_scale = scale

	add_to_group("enemies")

	if health:
		health.set_max_hp(data.max_health)
		if not health.died.is_connected(_on_died):
			health.died.connect(_on_died)
		if not health.health_changed.is_connected(_on_health_changed):
			health.health_changed.connect(_on_health_changed)

	if visual_slot and data.visual_model:
		if fallback_mesh:
			fallback_mesh.visible = false
		visual_slot.load_model(data.visual_model)
		visual_slot.play_animation(WALK_ANIMATION)

	_setup_hit_flash()

	if visual_slot:
		visual_slot.play_sound(Sfx.get_stream("enemy_spawn"), randf_range(0.9, 1.1), -10.0)

	global_position = _get_cell_position(cell)

	_register_in_cell(cell)

	for behavior_config in data.behaviors:
		if behavior_config == null:
			continue

		var behavior := behavior_config.create_behavior()
		if behavior == null:
			continue

		add_child(behavior)
		behavior.setup(self, world, behavior_config)
		_behaviors.append(behavior)

	_advance_target()

## Рухає ворога до центру наступної клітинки, якщо рух не заблоковано.
func _physics_process(delta: float) -> void:
	if _is_dying or movement_locked or data == null:
		return

	var to_target := _target_position - global_position
	var distance := to_target.length()
	if distance <= 0.001:
		_reach_target()
		return

	var step := data.move_speed * move_speed_multiplier * delta
	if step >= distance:
		global_position = _target_position
		_reach_target()
	else:
		global_position += to_target / distance * step

## Блокує або розблоковує рух ворога.
func set_movement_locked(value: bool) -> void:
	movement_locked = value

## Задає індивідуальний множник швидкості та кількість змін смуги.
func configure_movement(speed_multiplier: float, max_lane_changes: int = 0) -> void:
	move_speed_multiplier = maxf(speed_multiplier, 0.01)
	_lane_changes_remaining = maxi(max_lane_changes, 0)
	_lane_change_after_cells = randi_range(LANE_CHANGE_MIN_DELAY_CELLS, LANE_CHANGE_MAX_DELAY_CELLS) if _lane_changes_remaining > 0 else 0

	if visual_slot:
		visual_slot.set_animation_speed_scale(move_speed_multiplier)

## Повертає рослину в поточній клітинці ворога або null.
func get_plant_in_cell() -> PlantBase:
	if world == null or not world.get_plant_at.is_valid():
		return null
	return world.get_plant_at.call(cell)

## Повертає рослину в поточній або цільовій клітинці перед ворогом.
func get_plant_ahead() -> PlantBase:
	var current_plant := get_plant_in_cell()
	if is_instance_valid(current_plant):
		return current_plant

	if world == null or not world.get_plant_at.is_valid():
		return null

	var ahead_cell := _target_cell if _target_cell.x >= 0 else cell + MOVE_DIRECTION
	var next_plant: PlantBase = world.get_plant_at.call(ahead_cell)
	return next_plant if is_instance_valid(next_plant) else null

## Знімає ворога з поточної клітинки дошки (наприклад, перед вибухом).
func unregister_from_cell() -> void:
	_unregister()

## Остаточно прибирає ворога з дошки та знищує вузол.
func finalize_death() -> void:
	_is_dying = true
	_unregister()
	queue_free()

## Запускає доступну анімацію смерті та повертає її тривалість.
func play_death_animation() -> float:
	if visual_slot == null:
		return 0.0

	for anim_name in DEATH_ANIMATIONS:
		var length := visual_slot.get_animation_length(anim_name)
		if length > 0.0:
			visual_slot.play_animation(anim_name, true)
			return length

	return 0.0

## Запускає візуальний і звуковий відгук на отриману шкоду.
func _on_health_changed(current_hp: float, _max_hp: float) -> void:
	play_hit_feedback()

	if current_hp > 0.0 and visual_slot:
		visual_slot.play_sound(Sfx.get_stream("enemy_hit"), randf_range(0.9, 1.1), -4.0)

## Програє соковите моргання та легкий пульс при влучанні.
func play_hit_feedback() -> void:
	if _is_dying:
		return

	_play_hit_flash()
	_play_hit_punch()

## Створює спільний білий overlay для всіх мешів ворога.
func _setup_hit_flash() -> void:
	_hit_flash_material = StandardMaterial3D.new()
	_hit_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hit_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_flash_material.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	_apply_flash_overlay(self)

## Рекурсивно призначає overlay кожному мешу в дереві ворога.
func _apply_flash_overlay(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = _hit_flash_material

	for child in node.get_children():
		_apply_flash_overlay(child)

## Програє подвійне біле моргання.
func _play_hit_flash() -> void:
	if _hit_flash_material == null:
		return

	if _hit_flash_tween and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()

	_set_hit_flash_alpha(HIT_FLASH_PEAK)

	_hit_flash_tween = create_tween()
	_hit_flash_tween.tween_method(_set_hit_flash_alpha, HIT_FLASH_PEAK, 0.0, HIT_FLASH_OUT_DURATION)
	_hit_flash_tween.tween_method(_set_hit_flash_alpha, 0.0, HIT_FLASH_SECOND_PEAK, HIT_FLASH_IN_DURATION)
	_hit_flash_tween.tween_method(_set_hit_flash_alpha, HIT_FLASH_SECOND_PEAK, 0.0, HIT_FLASH_END_DURATION)

## Встановлює прозорість білого overlay.
func _set_hit_flash_alpha(alpha: float) -> void:
	if _hit_flash_material:
		_hit_flash_material.albedo_color.a = alpha

## Додає короткий scale-пульс, щоб удар відчувався соковито.
func _play_hit_punch() -> void:
	if _hit_punch_tween and _hit_punch_tween.is_valid():
		_hit_punch_tween.kill()

	scale = _base_scale
	_hit_punch_tween = create_tween()
	_hit_punch_tween.tween_property(self, "scale", _base_scale * HIT_PUNCH_SCALE, HIT_PUNCH_IN_DURATION) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_hit_punch_tween.tween_property(self, "scale", _base_scale, HIT_PUNCH_OUT_DURATION) \
		.set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT)

## Обробляє смерть: зупиняє рух і передає її поведінкам.
func _on_died() -> void:
	if _is_dying:
		return

	_is_dying = true
	movement_locked = true
	_unregister()

	Sfx.play_world("enemy_death", global_position, randf_range(0.9, 1.05), -2.0)

	for behavior in _behaviors:
		if behavior.on_death():
			return

	var death_length := play_death_animation()
	if death_length > 0.0:
		await get_tree().create_timer(death_length).timeout

	await _sink_through_board()
	queue_free()

## Провалює ворога крізь дошку перед остаточним очищенням.
func _sink_through_board() -> void:
	var target_position := global_position - Vector3.UP * SINK_DEPTH
	var tween := create_tween()
	tween.tween_property(self, "global_position", target_position, SINK_DURATION) \
		.set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	await tween.finished

## Фіксує досягнення центру цільової клітинки та обирає наступну.
func _reach_target() -> void:
	var previous_cell := cell
	cell = _target_cell
	_cells_travelled += 1
	if cell != previous_cell:
		_update_registration(previous_cell, cell)

	_advance_target()

## Визначає наступну клітинку руху або завершує шлях на краю дошки.
func _advance_target() -> void:
	var next_cell := _choose_next_cell()

	if not _is_valid_cell(next_cell):
		reached_board_end.emit(self)
		finalize_death()
		return

	_target_cell = next_cell
	_target_position = _get_cell_position(next_cell)

## Обирає наступну клітинку, інколи роблячи діагональний перехід у сусідній рядок.
func _choose_next_cell() -> Vector2i:
	var straight_cell := cell + MOVE_DIRECTION
	if _lane_changes_remaining <= 0 or _cells_travelled < _lane_change_after_cells:
		return straight_cell

	var lane_candidates: Array[Vector2i] = []
	for row_offset in [-1, 1]:
		var diagonal_cell := straight_cell + Vector2i(0, row_offset)
		if _is_valid_cell(diagonal_cell):
			lane_candidates.append(diagonal_cell)

	if lane_candidates.is_empty():
		return straight_cell

	_lane_changes_remaining -= 1
	return lane_candidates[randi() % lane_candidates.size()]

## Перевіряє, чи існує клітинка в межах дошки.
func _is_valid_cell(coords: Vector2i) -> bool:
	return world != null and world.is_valid_cell.is_valid() and world.is_valid_cell.call(coords)

## Повертає світову позицію центру клітинки з урахуванням висоти ешелону.
func _get_cell_position(coords: Vector2i) -> Vector3:
	if world == null or not world.get_cell_world_pos.is_valid():
		return global_position

	var base_position: Vector3 = world.get_cell_world_pos.call(coords)
	return base_position + Vector3.UP * data.height_offset

## Реєструє ворога в початковій клітинці.
func _register_in_cell(coords: Vector2i) -> void:
	if world == null or not world.update_cell_registration.is_valid():
		return

	_registered = true
	world.update_cell_registration.call(coords, coords, combat_layer)

## Оновлює реєстрацію ворога при переході між клітинками.
func _update_registration(old_coords: Vector2i, new_coords: Vector2i) -> void:
	if world == null or not world.update_cell_registration.is_valid():
		return

	_registered = true
	world.update_cell_registration.call(old_coords, new_coords, combat_layer)

## Знімає ворога з клітинки дошки.
func _unregister() -> void:
	if not _registered or world == null:
		return
	if not world.update_cell_registration.is_valid():
		return

	_registered = false
	world.update_cell_registration.call(cell, Vector2i(-1, -1), combat_layer)
