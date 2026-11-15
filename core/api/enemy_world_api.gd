extends RefCounted
class_name EnemyWorldAPI

var update_cell_registration: Callable # func(old_coords: Vector2i, new_coords: Vector2i, layer: BoardCell.CombatLayer) -> void
var get_cell_from_world: Callable      # func(world_pos: Vector3) -> Vector2i
var get_plant_at: Callable             # func(coords: Vector2i) -> PlantBase
var detonate_at: Callable              # func(coords: Vector2i, radius: int, damage: float, hit_air: bool) -> void
var get_cell_world_pos: Callable       # func(coords: Vector2i) -> Vector3
