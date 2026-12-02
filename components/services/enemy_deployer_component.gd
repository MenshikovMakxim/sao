extends Node
class_name EnemyDeployerComponent

@export var raycast: RayCast3D
@export var enemy_id: String = "test_ground_enemy"

## Повертає дошку під променем або null, якщо влучання немає.
func _get_valid_board() -> GameBoard:
	raycast.force_raycast_update()

	if not raycast.is_colliding():
		return null

	var collider = raycast.get_collider()
	if collider is GameBoard:
		return collider as GameBoard

	return null

## Спавнить ворога в клітинці під променем.
func try_spawn() -> void:
	var board := _get_valid_board()

	if board == null:
		return

	var hit_point = raycast.get_collision_point()
	var cell = board.get_cell_from_global(hit_point)

	board.try_spawning_enemy(cell, enemy_id)
