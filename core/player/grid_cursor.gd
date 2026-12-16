extends Node
class_name GridCursor

@export var raycast: RayCast3D
@export var planter_path: NodePath = ^"../Planter"
@export var valid_color: Color = Color(0.0, 1.0, 0.0, 0.5)
@export var invalid_color: Color = Color(1.0, 0.0, 0.0, 0.5)
@export var cooldown_color: Color = Color(0.55, 0.58, 0.55, 0.55)

var cursor: MeshInstance3D
var cursor_material: StandardMaterial3D
var _last_cell_size: float = -1.0
var _planter: PlanterComponent

## Створює меш курсора та додає його в поточну сцену.
func _ready() -> void:
	_planter = get_node_or_null(planter_path) as PlanterComponent

	cursor = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.5, 0.01, 0.5) 
	cursor.mesh = box

	cursor_material = StandardMaterial3D.new()
	cursor_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cursor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # Щоб тіні на столі не затемнювали підсвітку
	cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF 
	cursor.material_override = cursor_material

	add_child(cursor)
	cursor.hide()

## Позиціонує курсор на клітинці під променем і фарбує його за доступністю.
func _process(_delta: float) -> void:
	if not raycast or not raycast.is_colliding():
		cursor.hide()
		return
		
	var collider = raycast.get_collider()
	if not collider is GameBoard:
		cursor.hide()
		return
		
	var board := collider as GameBoard
	var hit_point = raycast.get_collision_point()
	var coords = board.get_cell_from_global(hit_point)

	# Дістаємо об'єкт клітинки (якщо поза сіткою — поверне null)
	var cell: BoardCell = board.data.get_cell(coords)
	if cell == null:
		cursor.hide()
		return
		
	cursor.show()

	# Оновлюємо розмір меша тільки якщо змінився cell_size
	var current_size = board.data.cell_size
	if not is_equal_approx(_last_cell_size, current_size) and cursor.mesh is BoxMesh:
		cursor.mesh.size = Vector3(current_size, 0.01, current_size)
		_last_cell_size = current_size
		
	# Позиціонуємо та вирівнюємо курсор по площині дошки
	cursor.global_basis = board.global_basis
	cursor.global_position = cell.world_position + (board.global_basis.y * 0.005)

	# Під час перезарядки маркер стає сірим незалежно від клітинки.
	if _planter and _planter.is_on_cooldown():
		cursor_material.albedo_color = cooldown_color
	elif cell.can_accept_plant():
		cursor_material.albedo_color = valid_color
	else:
		cursor_material.albedo_color = invalid_color
