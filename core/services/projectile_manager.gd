extends Node3D
class_name ProjectileManager

var board: GameBoard

## Публічний контракт для PlantWorldAPI.spawn_projectile.
func spawn_projectile(proj_data: ProjectileData, spawn_pos: Vector3, dir: Vector2i) -> void:
	if proj_data == null:
		return

	var proj := Globals.get_base_projectile()
	if proj == null:
		return

	add_child(proj)
	proj.tree_exited.connect(_on_projectile_destroyed.bind(proj.get_instance_id()))
	proj.setup(proj_data, board, spawn_pos, dir)

## Відстеження знищення (для дебагу, статистики або ефектів).
func _on_projectile_destroyed(_proj_id: int) -> void:
	pass
