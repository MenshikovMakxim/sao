extends Node3D
class_name DisplayDiorama

const SHOOTER_SCENE: PackedScene = preload("res://characters/plants/tscn/shooter.tscn")
const ORK_SCENE: PackedScene = preload("res://characters/enemies/tscn/ork.tscn")

@onready var _world_environment: WorldEnvironment = $WorldEnvironment
@onready var _key_light: DirectionalLight3D = $KeyLight
@onready var _fill_light: DirectionalLight3D = $FillLight
@onready var _backdrop: MeshInstance3D = $Backdrop

## Розставляє героїв меню, квітучий сад і болото та запускає анімації.
func _ready() -> void:
	_build_garden()
	_build_swamp()
	_spawn_character(SHOOTER_SCENE, Vector3(-1.42, -1.04, 0.55), -90.0, 3.6, "Idle", 0.9)
	_spawn_character(ORK_SCENE, Vector3(1.42, -1.05, 0.42), 90.0, 2.5, "Walk", 0.7)

## Перемикає освітлення діорами та фон між днем і ніччю.
func set_night(enabled: bool) -> void:
	if _backdrop and _backdrop.material_override is ShaderMaterial:
		var background := _backdrop.material_override as ShaderMaterial
		background.set_shader_parameter("night_amount", 1.0 if enabled else 0.0)

	if _world_environment and _world_environment.environment:
		var environment := _world_environment.environment
		if enabled:
			environment.background_color = Color(0.004, 0.006, 0.018)
			environment.ambient_light_color = Color(0.16, 0.24, 0.46)
			environment.ambient_light_energy = 0.34
		else:
			environment.background_color = Color(0.008, 0.016, 0.012)
			environment.ambient_light_color = Color(0.42, 0.54, 0.62)
			environment.ambient_light_energy = 0.65

	if _key_light:
		_key_light.light_color = (
			Color(0.44, 0.56, 0.95) if enabled else Color(1.0, 0.9, 0.7)
		)
		_key_light.light_energy = 0.9 if enabled else 1.5
	if _fill_light:
		_fill_light.light_color = (
			Color(0.2, 0.28, 0.62) if enabled else Color(0.48, 0.68, 0.9)
		)
		_fill_light.light_energy = 0.28 if enabled else 0.55

## Додає модель персонажа, масштабує її та вмикає циклічну анімацію.
func _spawn_character(
	scene: PackedScene,
	position: Vector3,
	yaw_degrees: float,
	scale_factor: float,
	animation_name: String,
	animation_speed: float
) -> Node3D:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = position
	model.rotation.y += deg_to_rad(yaw_degrees)
	model.scale *= scale_factor
	_play_looping_animation(model, animation_name, animation_speed)
	return model

## Запускає анімацію в циклі, якщо вона існує в моделі.
func _play_looping_animation(model: Node3D, animation_name: String, speed: float) -> void:
	var player := _find_animation_player(model)
	if player == null:
		return

	var names := player.get_animation_list()
	if names.is_empty():
		return

	if not player.has_animation(animation_name):
		animation_name = names[0]

	var animation := player.get_animation(animation_name)
	if animation:
		animation.loop_mode = Animation.LOOP_LINEAR

	player.speed_scale = speed
	player.play(animation_name)

## Рекурсивно шукає AnimationPlayer у дереві моделі.
func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer

	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found

	return null

## Створює квітучий сад на боці рослини.
func _build_garden() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331

	var soil_material := _make_material(Color(0.16, 0.075, 0.035), 1.0)
	var stem_material := _make_material(Color(0.12, 0.34, 0.09), 0.95)
	var leaf_material := _make_material(Color(0.19, 0.46, 0.12), 0.95)
	var flower_colors: Array[Color] = [
		Color(1.0, 0.46, 0.7),
		Color(1.0, 0.78, 0.26),
		Color(0.92, 0.94, 1.0),
		Color(0.86, 0.34, 0.72),
		Color(1.0, 0.56, 0.32),
	]

	var bed_mesh := CylinderMesh.new()
	bed_mesh.top_radius = 1.0
	bed_mesh.bottom_radius = 1.0
	bed_mesh.height = 0.025
	bed_mesh.radial_segments = 18
	bed_mesh.rings = 1
	_add_mesh(
		bed_mesh,
		soil_material,
		Vector3(-1.72, -1.055, -0.85),
		Vector3.ZERO,
		Vector3(1.2, 1.0, 0.78)
	)

	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.008
	stem_mesh.bottom_radius = 0.012
	stem_mesh.height = 0.16
	stem_mesh.radial_segments = 4
	stem_mesh.rings = 1

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.045
	head_mesh.height = 0.09
	head_mesh.radial_segments = 6
	head_mesh.rings = 3

	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.06
	leaf_mesh.height = 0.02
	leaf_mesh.radial_segments = 5
	leaf_mesh.rings = 2

	for index in 30:
		var angle := rng.randf_range(0.0, TAU)
		var radius := sqrt(rng.randf()) * 0.92
		var position: Vector3 = Vector3(
			-1.72 + cos(angle) * radius * 1.12,
			-1.045,
			-0.85 + sin(angle) * radius * 0.68
		)
		var height_scale := rng.randf_range(0.8, 1.5)
		_add_mesh(
			stem_mesh,
			stem_material,
			position + Vector3.UP * (0.08 * height_scale),
			Vector3.ZERO,
			Vector3(1.0, height_scale, 1.0)
		)
		var color := flower_colors[rng.randi_range(0, flower_colors.size() - 1)]
		_add_mesh(
			head_mesh,
			_make_material(color, 0.75),
			position + Vector3.UP * (0.16 * height_scale),
			Vector3.ZERO,
			Vector3(1.0, 1.0, 1.0)
		)
		if index % 4 == 0:
			_add_mesh(
				leaf_mesh,
				leaf_material,
				position + Vector3(0.045, 0.05, 0.0),
				Vector3(0.0, 0.0, 0.35),
				Vector3.ONE
			)

	_build_blossom_tree(Vector3(-2.35, -1.06, -1.25), 1.2, Color(1.0, 0.62, 0.8))
	_build_blossom_tree(Vector3(-2.15, -1.06, 0.35), 0.95, Color(1.0, 0.82, 0.9))
	_build_blossom_tree(Vector3(-0.92, -1.06, -1.65), 0.8, Color(1.0, 0.7, 0.85))

## Створює невелике дерево з рожевою квітучою кроною.
func _build_blossom_tree(base_position: Vector3, scale_factor: float, blossom_color: Color) -> void:
	var tree := Node3D.new()
	tree.position = base_position
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)

	var trunk_material := _make_material(Color(0.28, 0.14, 0.07), 0.98)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.045
	trunk_mesh.bottom_radius = 0.075
	trunk_mesh.height = 0.62
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	_add_mesh(trunk_mesh, trunk_material, Vector3(0.0, 0.31, 0.0), Vector3.ZERO, Vector3.ONE, tree)

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 2.0
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 4
	var crown_material := _make_material(blossom_color, 0.86)
	var crown_blobs := [
		{"pos": Vector3(0.0, 0.78, 0.0), "scale": Vector3(0.43, 0.34, 0.4)},
		{"pos": Vector3(0.26, 0.68, 0.05), "scale": Vector3(0.28, 0.24, 0.27)},
		{"pos": Vector3(-0.23, 0.7, -0.06), "scale": Vector3(0.25, 0.22, 0.24)},
	]
	for blob in crown_blobs:
		_add_mesh(
			crown_mesh,
			crown_material,
			blob["pos"] as Vector3,
			Vector3.ZERO,
			blob["scale"] as Vector3,
			tree
		)

## Створює болото з калюжею, лататтям, очеретом і вологими купинами на боці ворога.
func _build_swamp() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	var water_material := _make_material(Color(0.055, 0.105, 0.08), 0.28)
	water_material.metallic = 0.08
	var mud_material := _make_material(Color(0.13, 0.09, 0.045), 1.0)
	var lily_material := _make_material(Color(0.17, 0.42, 0.14), 0.85)
	var reed_material := _make_material(Color(0.23, 0.34, 0.12), 0.95)
	var cattail_material := _make_material(Color(0.31, 0.2, 0.09), 0.9)
	var rock_material := _make_material(Color(0.27, 0.28, 0.24), 1.0)

	var pool_mesh := CylinderMesh.new()
	pool_mesh.top_radius = 1.0
	pool_mesh.bottom_radius = 1.0
	pool_mesh.height = 0.018
	pool_mesh.radial_segments = 16
	pool_mesh.rings = 1
	_add_mesh(
		pool_mesh,
		water_material,
		Vector3(1.72, -1.055, -1.0),
		Vector3.ZERO,
		Vector3(1.18, 1.0, 0.72)
	)
	_add_mesh(
		pool_mesh,
		water_material,
		Vector3(0.95, -1.052, -1.52),
		Vector3.ZERO,
		Vector3(0.62, 1.0, 0.42)
	)

	var mound_mesh := SphereMesh.new()
	mound_mesh.radius = 1.0
	mound_mesh.height = 2.0
	mound_mesh.radial_segments = 8
	mound_mesh.rings = 4
	for mound in [
		Vector3(0.85, -1.06, -0.76),
		Vector3(2.45, -1.06, -0.82),
		Vector3(1.66, -1.06, -1.72),
		Vector3(2.2, -1.06, -1.32),
	]:
		_add_mesh(
			mound_mesh,
			mud_material,
			mound,
			Vector3.ZERO,
			Vector3(rng.randf_range(0.42, 0.66), rng.randf_range(0.06, 0.11), rng.randf_range(0.28, 0.45))
		)

	var lily_mesh := CylinderMesh.new()
	lily_mesh.top_radius = 1.0
	lily_mesh.bottom_radius = 1.0
	lily_mesh.height = 0.012
	lily_mesh.radial_segments = 10
	lily_mesh.rings = 1
	for index in 10:
		var angle := rng.randf_range(0.0, TAU)
		var radius := sqrt(rng.randf()) * 0.76
		var position: Vector3 = Vector3(
			1.72 + cos(angle) * radius * 1.05,
			-1.042,
			-1.0 + sin(angle) * radius * 0.6
		)
		var lily_scale := rng.randf_range(0.07, 0.14)
		_add_mesh(
			lily_mesh,
			lily_material,
			position,
			Vector3(0.0, rng.randf_range(0.0, TAU), 0.0),
			Vector3(lily_scale, 1.0, lily_scale * rng.randf_range(0.75, 1.0))
		)

	var reed_mesh := CylinderMesh.new()
	reed_mesh.top_radius = 0.008
	reed_mesh.bottom_radius = 0.012
	reed_mesh.height = 0.52
	reed_mesh.radial_segments = 4
	reed_mesh.rings = 1
	var cattail_mesh := CylinderMesh.new()
	cattail_mesh.top_radius = 0.032
	cattail_mesh.bottom_radius = 0.032
	cattail_mesh.height = 0.13
	cattail_mesh.radial_segments = 5
	cattail_mesh.rings = 1

	for cluster in [Vector3(2.15, -1.05, -1.18), Vector3(0.76, -1.05, -1.45), Vector3(2.34, -1.05, -0.62)]:
		for index in 5:
			var offset := Vector3(rng.randf_range(-0.13, 0.13), 0.0, rng.randf_range(-0.13, 0.13))
			var height_scale := rng.randf_range(0.75, 1.3)
			var position: Vector3 = cluster + offset
			_add_mesh(
				reed_mesh,
				reed_material,
				position + Vector3.UP * (0.26 * height_scale),
				Vector3(0.0, 0.0, rng.randf_range(-0.09, 0.09)),
				Vector3(1.0, height_scale, 1.0)
			)
			if index % 2 == 0:
				_add_mesh(
					cattail_mesh,
					cattail_material,
					position + Vector3.UP * (0.5 * height_scale),
					Vector3.ZERO,
					Vector3.ONE
				)

	for index in 5:
		_add_mesh(
			mound_mesh,
			rock_material,
			Vector3(
				rng.randf_range(0.72, 2.5),
				-1.04,
				rng.randf_range(-1.8, -0.55)
			),
			Vector3.ZERO,
			Vector3(rng.randf_range(0.07, 0.16), rng.randf_range(0.045, 0.09), rng.randf_range(0.06, 0.13))
		)

## Створює простий матовий матеріал заданого кольору.
func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

## Додає MeshInstance3D з мешем, матеріалом і трансформацією до вказаного батька.
func _add_mesh(
	mesh: Mesh,
	material: Material,
	position: Vector3,
	rotation: Vector3 = Vector3.ZERO,
	scale_factor: Vector3 = Vector3.ONE,
	parent: Node3D = null
) -> MeshInstance3D:
	if parent == null:
		parent = self

	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.rotation = rotation
	instance.scale = scale_factor
	parent.add_child(instance)
	return instance
