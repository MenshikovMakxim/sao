extends Node
class_name BoardData

@export_category("Налаштування сітки")
@export var grid_size: Vector2i = Vector2i(9, 5)
@export var cell_size: float = 0.5

# Словник: Vector2i -> BoardCell
var _cells: Dictionary = {}

## Ініціалізує сітку відносно глобального центру дошки.
func initialize_grid(board_transform: Transform3D) -> void:
	_cells.clear()
	
	var half_width = (grid_size.x * cell_size) / 2.0
	var half_height = (grid_size.y * cell_size) / 2.0
	
	for x in range(grid_size.x):
		for y in range(grid_size.y):
			var coords = Vector2i(x, y)
			var local_center = Vector3(
				(x * cell_size) + (cell_size / 2.0) - half_width,
				0.0,
				(y * cell_size) + (cell_size / 2.0) - half_height
			)
			# Конвертуємо локальний центр клітинки у світові координати (враховуючи поворот/позицію столу)
			var world_pos = board_transform * local_center
			_cells[coords] = BoardCell.new(coords, world_pos)

## Конвертує світову точку у координати клітинки (або (-1, -1) поза сіткою).
func get_coords_from_world(world_pos: Vector3, board_transform: Transform3D) -> Vector2i:
	var local_pos = board_transform.affine_inverse() * world_pos
	
	local_pos.x += (grid_size.x * cell_size) / 2.0
	local_pos.z += (grid_size.y * cell_size) / 2.0
	
	var grid_x = int(floor(local_pos.x / cell_size))
	var grid_z = int(floor(local_pos.z / cell_size))
	
	var coords = Vector2i(grid_x, grid_z)
	return coords if is_valid_coords(coords) else Vector2i(-1, -1)

## Повертає клітинку за координатами або null, якщо її немає.
func get_cell(coords: Vector2i) -> BoardCell:
	return _cells.get(coords, null)

## Чи існують координати в межах сітки.
func is_valid_coords(coords: Vector2i) -> bool:
	return _cells.has(coords)

# --- Просторові запити ---

## Повертає клітинки вздовж напрямку до першої відсутньої або заданої довжини.
func get_cells_in_line(start: Vector2i, dir: Vector2i, length: int) -> Array[BoardCell]:
	var result: Array[BoardCell] = []
	for i in range(1, length + 1):
		var cell = get_cell(start + dir * i)
		if cell:
			result.append(cell)
		else:
			break
	return result

## Повертає всі клітинки в квадратному радіусі навколо центру.
func get_cells_in_radius(center: Vector2i, radius: int) -> Array[BoardCell]:
	var result: Array[BoardCell] = []
	for x in range(center.x - radius, center.x + radius + 1):
		for y in range(center.y - radius, center.y + radius + 1):
			var cell = get_cell(Vector2i(x, y))
			if cell:
				result.append(cell)
	return result
