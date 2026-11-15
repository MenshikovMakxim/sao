extends RefCounted
class_name BoardCell

var coords: Vector2i
var world_position: Vector3
var is_blocked: bool = false

var planted_unit: PlantBase = null

# Вороги, розділені по ешелонах
var ground_enemies: Array[Node3D] = []
var air_enemies: Array[Node3D] = []

## Створює клітинку з координатами сітки та світовою позицією центру.
func _init(p_coords: Vector2i, p_world_pos: Vector3) -> void:
	coords = p_coords
	world_position = p_world_pos

# ==========================================
# РОСЛИНИ
# ==========================================

## Прив'язує рослину до клітинки.
func plant(plant_unit: PlantBase) -> void:
	planted_unit = plant_unit

## Чи зайнята клітинка живою рослиною.
func is_occupied_by_plant() -> bool:
	return is_instance_valid(planted_unit)

## Чи може клітинка прийняти нову рослину.
func can_accept_plant() -> bool:
	return not is_blocked and not is_occupied_by_plant()

# ==========================================
# ВОРОГИ
# ==========================================

## Додає ворога до відповідного ешелону клітинки.
func add_enemy(enemy: Node3D, layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> void:
	var list := _get_enemy_list(layer)
	if not list.has(enemy):
		list.append(enemy)

## Прибирає ворога з відповідного ешелону клітинки.
func remove_enemy(enemy: Node3D, layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> void:
	_get_enemy_list(layer).erase(enemy)

## Чи є живі вороги у вказаному ешелоні.
func has_enemies(layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> bool:
	var list := _get_enemy_list(layer)
	_prune(list)
	return not list.is_empty()

## Повертає першого живого ворога у вказаному ешелоні або null.
func get_first_enemy(layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> Node3D:
	var list := _get_enemy_list(layer)
	_prune(list)
	return list[0] if not list.is_empty() else null

## Повертає копію списку живих ворогів у вказаному ешелоні.
func get_all_enemies(layer: Types.CombatLayer = Types.CombatLayer.GROUND) -> Array[Node3D]:
	var list := _get_enemy_list(layer)
	_prune(list)

	var result: Array[Node3D] = []
	result.append_array(list)
	return result

## Повертає масив ворогів для вказаного ешелону.
func _get_enemy_list(layer: Types.CombatLayer) -> Array[Node3D]:
	return air_enemies if layer == Types.CombatLayer.AIR else ground_enemies

## Видаляє з масиву ворогів, чиї вузли вже недійсні.
func _prune(list: Array[Node3D]) -> void:
	for i in range(list.size() - 1, -1, -1):
		if not is_instance_valid(list[i]):
			list.remove_at(i)
