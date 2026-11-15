extends Node
class_name PlanterComponent

@export var raycast: RayCast3D

## Повертає дошку під променем або null, якщо влучання немає.
func _get_valid_board() -> GameBoard:
	raycast.force_raycast_update()

	if not raycast.is_colliding():
		return null
		
	var collider = raycast.get_collider()
	if collider is GameBoard:
		return collider as GameBoard 
		
	return null
	
## Садить насінину в клітинку під променем.
func try_plant(seed_id: String) -> void:
	var board := _get_valid_board()

	if board == null:
		return 
		
	var hit_point = raycast.get_collision_point()
	var cell = board.get_cell_from_global(hit_point)
	
	board.try_planting(cell, seed_id)
