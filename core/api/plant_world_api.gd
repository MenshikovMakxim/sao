extends RefCounted
class_name PlantWorldAPI

# Дії, які дошка надає компонентам рослини (заповнюються лямбдами під час посадки)
var check_enemy_line: Callable      # func(range_cells: int) -> bool
var get_enemies_in_radius: Callable # func(radius: int) -> Array[Node3D]
var spawn_projectile: Callable      # func(proj_data: ProjectileData, pos: Vector3, dir: Vector2i) -> void
var spawn_resource: Callable        # func(pos: Vector3, amount: int) -> void
var destroy_self: Callable          # func() -> void (щоб коректно вичистити рослину з BoardData)
