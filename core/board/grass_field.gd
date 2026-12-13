extends MultiMeshInstance3D
class_name GrassField

const BLADES := [
	{"yaw": 0.0, "height": 1.0, "width": 0.62, "offset": Vector2(0.0, 0.0), "lean": 0.0},
	{"yaw": 1.05, "height": 0.82, "width": 0.52, "offset": Vector2(0.1, 0.02), "lean": 0.12},
	{"yaw": 2.1, "height": 0.9, "width": 0.56, "offset": Vector2(-0.09, 0.06), "lean": -0.1},
	{"yaw": 3.2, "height": 0.72, "width": 0.48, "offset": Vector2(-0.02, -0.08), "lean": 0.06},
]

@export_category("Щільність")
@export var tuft_count: int = 5500
@export var area_padding: float = 0.015
@export var random_seed: int = 1337

@export_category("Розміри")
@export var root_height: float = -0.03
@export var min_height: float = 0.035
@export var max_height: float = 0.065
@export var min_width: float = 0.032
@export var max_width: float = 0.058

@onready var _board_data: BoardData = get_node_or_null("../Data") as BoardData

## Будує об'ємне поле трави над дошкою під час готовності вузла.
func _ready() -> void:
	_build_grass()

## Створює MultiMesh із випадково розміщеними пучками трави.
func _build_grass() -> void:
	if _board_data == null or tuft_count <= 0:
		return

	var half_size := Vector2(_board_data.grid_size) * _board_data.cell_size * 0.5
	half_size -= Vector2.ONE * area_padding

	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	field.mesh = _create_tuft_mesh()
	field.instance_count = tuft_count

	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed

	for i in tuft_count:
		var position := Vector3(
			rng.randf_range(-half_size.x, half_size.x),
			root_height,
			rng.randf_range(-half_size.y, half_size.y)
		)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		basis = basis * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22))
		basis = basis * Basis(Vector3.FORWARD, rng.randf_range(-0.22, 0.22))
		basis = basis.scaled(Vector3(
			rng.randf_range(min_width, max_width),
			rng.randf_range(min_height, max_height),
			rng.randf_range(min_width, max_width)
		))

		field.set_instance_transform(i, Transform3D(basis, position))
		field.set_instance_custom_data(i, Color(rng.randf(), 0.0, 0.0, 0.0))

	multimesh = field
	custom_aabb = AABB(
		Vector3(-half_size.x, root_height, -half_size.y),
		Vector3(half_size.x * 2.0, max_height + 0.05, half_size.y * 2.0)
	)

## Створює один пучок із кількох схрещених трикутних травинок.
func _create_tuft_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()

	for blade in BLADES:
		_append_blade(
			vertices,
			uvs,
			normals,
			float(blade["yaw"]),
			float(blade["height"]),
			float(blade["width"]),
			blade["offset"] as Vector2,
			float(blade["lean"])
		)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## Додає одну трикутну травинку до масивів меша.
func _append_blade(
	vertices: PackedVector3Array,
	uvs: PackedVector2Array,
	normals: PackedVector3Array,
	yaw: float,
	height: float,
	width: float,
	offset: Vector2,
	lean: float
) -> void:
	var direction := Vector3(cos(yaw), 0.0, sin(yaw))
	var side := Vector3(-direction.z, 0.0, direction.x) * (width * 0.5)
	var base := Vector3(offset.x, 0.0, offset.y)
	var tip := base + direction * lean + Vector3.UP * height

	vertices.append(base - side)
	vertices.append(base + side)
	vertices.append(tip)

	uvs.append(Vector2(0.0, 0.0))
	uvs.append(Vector2(1.0, 0.0))
	uvs.append(Vector2(0.5, 1.0))

	normals.append(Vector3.UP)
	normals.append(Vector3.UP)
	normals.append(Vector3.UP)
