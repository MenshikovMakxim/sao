extends StaticBody3D
class_name GameBoard

signal resource_generated(world_pos: Vector3, amount: int)
signal enemy_spawned(enemy: EnemyBase)
signal wave_started(wave_number: int, is_flag_wave: bool)
signal level_completed
signal level_failed

@export var auto_start: bool = true

@onready var data: BoardData = $Data
@onready var spawner: PlantSpawner = $PlantSpawner
@onready var enemy_spawner: EnemySpawner = $Enemies
@onready var proj_manager: ProjectileManager = $ProjectileManager

var _level_failed: bool = false
var _level_completed: bool = false
var _level_active: bool = false
var _enemies_spawned: int = 0

## Підключає менеджери, будує сітку та за потреби запускає автоматичні хвилі.
func _ready() -> void:
	proj_manager.board = self
	data.initialize_grid(global_transform)
	enemy_spawner.setup(self)
	enemy_spawner.enemy_reached_end.connect(_on_enemy_reached_end)
	enemy_spawner.enemy_spawned.connect(_on_enemy_spawned)
	enemy_spawner.wave_started.connect(_on_wave_started)
	enemy_spawner.all_waves_completed.connect(_on_all_waves_completed)
	if auto_start:
		_level_active = true
		enemy_spawner.start_level()

## Застосовує параметри рівня та запускає його хвилі.
func start_level(level: LevelData) -> void:
	Globals.current_level = level
	_level_failed = false
	_level_completed = false
	_level_active = true
	_enemies_spawned = 0
	var backdrop := get_parent().get_node_or_null("Backdrop") as WorldBackdrop
	if backdrop:
		backdrop.set_night(level.is_night)
	enemy_spawner.apply_level(level)
	enemy_spawner.start_level()

## Повертає кількість ворогів, заспавнених у поточному рівні.
func get_enemies_spawned() -> int:
	return _enemies_spawned

## Повертає true, якщо рівень уже програно.
func is_level_failed() -> bool:
	return _level_failed

## Повертає true, якщо рівень успішно завершено.
func is_level_completed() -> bool:
	return _level_completed

## Чи порожня клітинка (без рослини та наземних ворогів).
func is_cell_empty(coords: Vector2i) -> bool:
	var cell = data.get_cell(coords)
	if cell == null:
		return false
	return not cell.is_occupied_by_plant() and not cell.has_enemies(Types.CombatLayer.GROUND)

## Садить рослину в клітинку та повертає успіх операції.
func try_planting(coords: Vector2i, seed_id: String) -> bool:
	if _level_failed or _level_completed:
		return false

	var cell = data.get_cell(coords)
	if cell == null or not cell.can_accept_plant():
		return false

	var plant_data = Globals.get_plant(seed_id)
	if plant_data == null:
		return false

	var api = _create_api_for_cell(cell)
	var new_plant = spawner.spawn(plant_data, cell.world_position, api)

	if new_plant == null:
		return false

	cell.plant(new_plant)
	return true

## Спавнить ворога заданого типу в клітинці та повертає успіх операції.
func try_spawning_enemy(coords: Vector2i, enemy_id: String) -> bool:
	if _level_failed or _level_completed or not data.is_valid_coords(coords):
		return false

	var enemy_data := Globals.get_enemy(enemy_id)
	if enemy_data == null:
		return false

	return enemy_spawner.spawn_enemy(coords, enemy_data) != null

## Переводить світову позицію в координати клітинки дошки.
func get_cell_from_global(global_pos: Vector3) -> Vector2i:
	return data.get_coords_from_world(global_pos, global_transform)

## Повертає світову позицію центру клітинки.
func get_spawn_position(coords: Vector2i) -> Vector3:
	var cell = data.get_cell(coords)
	return cell.world_position if cell else global_position

## Зупиняє хвилі, блокує рух ворогів і повідомляє про програш.
func _on_enemy_reached_end(_enemy: EnemyBase) -> void:
	if _level_failed:
		return

	_level_failed = true
	_level_active = false
	enemy_spawner.stop()
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyBase and is_instance_valid(node):
			(node as EnemyBase).set_movement_locked(true)
	level_failed.emit()

## Оновлює лічильник і передає назовні подію спавну ворога.
func _on_enemy_spawned(enemy: EnemyBase) -> void:
	_enemies_spawned += 1
	enemy_spawned.emit(enemy)

## Передає назовні початок нової хвилі.
func _on_wave_started(wave_number: int, is_flag_wave: bool) -> void:
	wave_started.emit(wave_number, is_flag_wave)

## Завершує рівень перемогою, якщо всі хвилі вже відпрацювали.
func _on_all_waves_completed() -> void:
	if not _level_active or _level_failed or _level_completed:
		return

	_level_completed = true
	_level_active = false
	level_completed.emit()

# --- Приватні хелпери для API ---

## Створює контракт PlantWorldAPI, прив'язаний до конкретної клітинки.
func _create_api_for_cell(cell: BoardCell) -> PlantWorldAPI:
	var api = PlantWorldAPI.new()

	api.check_enemy_line = func(range_cells: int, layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> bool:
		return _has_enemy_in_line(cell.coords, Vector2i(1, 0), range_cells, layer)

	api.spawn_projectile = func(proj_data: ProjectileData, pos: Vector3, dir: Vector2i) -> void:
		proj_manager.spawn_projectile(proj_data, pos, dir)

	api.get_enemies_in_radius = func(radius: int, layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> Array[Node3D]:
		return _get_enemies_around(cell.coords, radius, layer)

	api.spawn_resource = func(pos: Vector3, amount: int) -> void:
		resource_generated.emit(pos, amount)

	api.destroy_self = func() -> void:
		cell.planted_unit = null

	return api

## Створює контракт EnemyWorldAPI, прив'язаний до конкретного ворога.
func create_api_for_enemy(enemy: EnemyBase) -> EnemyWorldAPI:
	var api = EnemyWorldAPI.new()

	api.update_cell_registration = func(old_coords: Vector2i, new_coords: Vector2i, layer: Types.CombatLayer) -> void:
		var new_cell = data.get_cell(new_coords)
		if new_cell:
			new_cell.add_enemy(enemy, layer)
		if old_coords != new_coords:
			var old_cell = data.get_cell(old_coords)
			if old_cell:
				old_cell.remove_enemy(enemy, layer)

	api.get_cell_from_world = func(world_pos: Vector3) -> Vector2i:
		return data.get_coords_from_world(world_pos, global_transform)

	api.get_plant_at = func(coords: Vector2i) -> PlantBase:
		var cell = data.get_cell(coords)
		if cell == null or not cell.is_occupied_by_plant():
			return null
		return cell.planted_unit

	api.detonate_at = func(coords: Vector2i, radius: int, damage: float, hit_air: bool) -> void:
		_detonate_at(coords, radius, damage, hit_air)

	api.get_cell_world_pos = func(coords: Vector2i) -> Vector3:
		var cell = data.get_cell(coords)
		return cell.world_position if cell else global_position

	api.is_valid_cell = func(coords: Vector2i) -> bool:
		return data.is_valid_coords(coords)

	return api

## Наносить шкоду від вибуху рослинам і, за потреби, повітряним ворогам.
func _detonate_at(coords: Vector2i, radius: int, damage: float, hit_air: bool) -> void:
	for cell in data.get_cells_in_radius(coords, maxi(radius, 0)):
		var plant := cell.planted_unit
		if is_instance_valid(plant) and plant.health:
			plant.health.take_damage(damage)

		if not hit_air:
			continue

		for enemy in cell.get_all_enemies(Types.CombatLayer.AIR):
			if enemy is EnemyBase and is_instance_valid(enemy):
				var air_enemy := enemy as EnemyBase
				if air_enemy.health:
					air_enemy.health.take_damage(damage)

## Перевіряє, чи є ворог у лінії від клітинки в заданому напрямку.
func _has_enemy_in_line(from_coords: Vector2i, dir: Vector2i, max_range: int, layer: Types.CombatLayer) -> bool:
	for c in data.get_cells_in_line(from_coords, dir, max_range):
		if c.has_enemies(layer):
			return true
	return false

## Збирає всіх ворогів у радіусі навколо центру.
func _get_enemies_around(center: Vector2i, radius: int, layer: Types.CombatLayer) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for c in data.get_cells_in_radius(center, radius):
		result.append_array(c.get_all_enemies(layer))
	return result
