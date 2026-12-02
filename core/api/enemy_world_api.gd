extends RefCounted
class_name EnemyWorldAPI

## func(old_coords: Vector2i, new_coords: Vector2i, layer: Types.CombatLayer) -> void
var update_cell_registration: Callable
## func(world_pos: Vector3) -> Vector2i
var get_cell_from_world: Callable
## func(coords: Vector2i) -> PlantBase
var get_plant_at: Callable
## func(coords: Vector2i, radius: int, damage: float, hit_air: bool) -> void
var detonate_at: Callable
## func(coords: Vector2i) -> Vector3
var get_cell_world_pos: Callable
## func(coords: Vector2i) -> bool
var is_valid_cell: Callable
