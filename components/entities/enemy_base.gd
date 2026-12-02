extends Node3D
class_name EnemyBase

const MOVE_DIRECTION := Vector2i(-1, 0)
const WALK_ANIMATION := "Walk"
const DEATH_ANIMATIONS := ["Dead", "Death"]
const SINK_DURATION := 0.5
const SINK_DEPTH := 1.5

@onready var visual_slot: VisualSlot = $VisualSlot
@onready var health: HealthComponent = $HealthComponent
@onready var fallback_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")

var data: EnemyData
var world: EnemyWorldAPI
var cell: Vector2i = Vector2i(-1, -1)
var combat_layer: Types.CombatLayer = Types.CombatLayer.GROUND
var movement_locked: bool = false

var _behaviors: Array[EnemyBehavior] = []
var _target_cell: Vector2i = Vector2i(-1, -1)
var _target_position: Vector3
var _registered: bool = false
var _is_dying: bool = false

## Ініціалізує ворога даними, здоров'ям, моделлю, позицією та поведінками.
func initialize(p_data: EnemyData, p_world: EnemyWorldAPI, start_cell: Vector2i) -> void:
	data = p_data
	world = p_world
	cell = start_cell
	combat_layer = data.combat_layer

	add_to_group("enemies")

	if health:
		health.set_max_hp(data.max_health)
		if not health.died.is_connected(_on_died):
			health.died.connect(_on_died)

	if visual_slot and data.visual_model:
		if fallback_mesh:
			fallback_mesh.visible = false
		visual_slot.load_model(data.visual_model)
		visual_slot.play_animation(WALK_ANIMATION)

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

	var step := data.move_speed * delta
	if step >= distance:
		global_position = _target_position
		_reach_target()
	else:
		global_position += to_target / distance * step

## Блокує або розблоковує рух ворога.
func set_movement_locked(value: bool) -> void:
	movement_locked = value

## Повертає рослину в поточній клітинці ворога або null.
func get_plant_in_cell() -> PlantBase:
	if world == null or not world.get_plant_at.is_valid():
		return null
	return world.get_plant_at.call(cell)

## Повертає рослину в поточній або наступній клітинці перед ворогом.
func get_plant_ahead() -> PlantBase:
	var current_plant := get_plant_in_cell()
	if is_instance_valid(current_plant):
		return current_plant

	if world == null or not world.get_plant_at.is_valid():
		return null

	var next_plant: PlantBase = world.get_plant_at.call(cell + MOVE_DIRECTION)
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

## Обробляє смерть: зупиняє рух і передає її поведінкам.
func _on_died() -> void:
	if _is_dying:
		return

	_is_dying = true
	movement_locked = true
	_unregister()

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
	if cell != previous_cell:
		_update_registration(previous_cell, cell)

	_advance_target()

## Визначає наступну клітинку руху або завершує шлях на краю дошки.
func _advance_target() -> void:
	var next_cell := cell + MOVE_DIRECTION

	if world == null or not world.is_valid_cell.is_valid() or not world.is_valid_cell.call(next_cell):
		finalize_death()
		return

	_target_cell = next_cell
	_target_position = _get_cell_position(next_cell)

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
