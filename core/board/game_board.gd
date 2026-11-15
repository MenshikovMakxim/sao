extends StaticBody3D
class_name GameBoard

signal resource_generated(world_pos: Vector3, amount: int)

@onready var data: BoardData = $Data
@onready var spawner: PlantSpawner = $PlantSpawner
@onready var enemy_spawner: EnemySpawner = $Enemies
@onready var proj_manager: ProjectileManager = $ProjectileManager

## Підключає менеджер снарядів і будує сітку за трансформацією дошки.
func _ready() -> void:
	proj_manager.board = self
	data.initialize_grid(global_transform)

## Чи порожня клітинка (без рослини та наземних ворогів).
func is_cell_empty(coords: Vector2i) -> bool:
	var cell = data.get_cell(coords)
	if cell == null:
		return false
	return not cell.is_occupied_by_plant() and not cell.has_enemies(Types.CombatLayer.GROUND)

## Садить рослину в клітинку та повертає успіх операції.
func try_planting(coords: Vector2i, seed_id: String) -> bool:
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

## Спавнить ворога в заданій клітинці та повертає успіх операції.
func try_spawning_enemy(coords: Vector2i) -> bool:
	if not data.is_valid_coords(coords):
		return false
	return enemy_spawner.spawn(self, coords) != null

## Переводить світову позицію в координати клітинки дошки.
func get_cell_from_global(global_pos: Vector3) -> Vector2i:
	return data.get_coords_from_world(global_pos, global_transform)

## Повертає світову позицію центру клітинки.
func get_spawn_position(coords: Vector2i) -> Vector3:
	var cell = data.get_cell(coords)
	return cell.world_position if cell else global_position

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
