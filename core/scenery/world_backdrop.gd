extends Node3D
class_name WorldBackdrop

const GROUND_SHADER: Shader = preload("res://core/scenery/shaders/backdrop_ground.gdshader")
const GROUND_Y := -0.665
const WINDMILL_SPEED := 0.65

@export var random_seed: int = 2026
@export var field_size: float = 150.0
@export var tree_count: int = 34
@export var configure_world: bool = true

var _rng := RandomNumberGenerator.new()
var _ground_material: ShaderMaterial
var _trunk_material: StandardMaterial3D
var _wood_material: StandardMaterial3D
var _roof_material: StandardMaterial3D
var _barn_material: StandardMaterial3D
var _windmill_material: StandardMaterial3D
var _trim_material: StandardMaterial3D
var _cloud_material: StandardMaterial3D
var _foliage_materials: Array[StandardMaterial3D] = []
var _pine_materials: Array[StandardMaterial3D] = []
var _hill_materials: Array[StandardMaterial3D] = []
var _mountain_material: StandardMaterial3D
var _windmill_blades: Node3D
var _world_environment: WorldEnvironment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _cloud_layer: Node3D
var _night_layer: Node3D

## Будує декоративне оточення навколо дошки та налаштовує небо, світло й туман.
func _ready() -> void:
	_rng.seed = random_seed
	_create_materials()

	if configure_world:
		_configure_environment()
		_configure_sun()

	_build_ground()
	_build_hills()
	_build_mountains()
	_build_trees()
	_build_fence()
	_build_barn()
	_build_windmill()
	_build_clouds()
	_build_night_layer()

## Обертає лопаті вітряка, щоб фон відчувався живим.
func _process(delta: float) -> void:
	if _windmill_blades:
		_windmill_blades.rotate_z(delta * WINDMILL_SPEED)

## Створює спільні матеріали для всіх елементів фону.
func _create_materials() -> void:
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = GROUND_SHADER

	_trunk_material = _create_material(Color(0.24, 0.13, 0.06), 0.96)
	_wood_material = _create_material(Color(0.34, 0.2, 0.09), 0.94)
	_roof_material = _create_material(Color(0.2, 0.1, 0.075), 0.92)
	_barn_material = _create_material(Color(0.52, 0.12, 0.075), 0.88)
	_windmill_material = _create_material(Color(0.74, 0.68, 0.53), 0.9)
	_trim_material = _create_material(Color(0.9, 0.86, 0.7), 0.85)
	_mountain_material = _create_material(Color(0.29, 0.36, 0.34), 1.0)

	_foliage_materials = [
		_create_material(Color(0.1, 0.29, 0.12), 0.98),
		_create_material(Color(0.15, 0.38, 0.15), 0.98),
		_create_material(Color(0.24, 0.48, 0.18), 0.98),
	]
	_pine_materials = [
		_create_material(Color(0.055, 0.23, 0.15), 0.98),
		_create_material(Color(0.075, 0.3, 0.18), 0.98),
		_create_material(Color(0.1, 0.35, 0.2), 0.98),
	]
	_hill_materials = [
		_create_material(Color(0.11, 0.27, 0.11), 1.0),
		_create_material(Color(0.15, 0.32, 0.13), 1.0),
		_create_material(Color(0.19, 0.31, 0.17), 1.0),
	]
	_cloud_material = _create_material(Color(1.0, 0.95, 0.86), 1.0)
	_cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

## Налаштовує процедурне небо, м'яке освітлення та серпанок у далині.
func _configure_environment() -> void:
	var world_environment := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_environment == null:
		return

	var environment := world_environment.environment
	if environment == null:
		environment = Environment.new()
		world_environment.environment = environment

	_world_environment = world_environment
	var sky_material := ProceduralSkyMaterial.new()
	_sky_material = sky_material
	sky_material.sky_top_color = Color(0.17, 0.39, 0.68)
	sky_material.sky_horizon_color = Color(0.98, 0.73, 0.47)
	sky_material.sky_curve = 0.16
	sky_material.sky_energy_multiplier = 1.1
	sky_material.ground_bottom_color = Color(0.11, 0.2, 0.1)
	sky_material.ground_horizon_color = Color(0.61, 0.56, 0.38)
	sky_material.ground_curve = 0.1
	sky_material.ground_energy_multiplier = 0.5
	sky_material.sun_angle_max = 24.0
	sky_material.sun_curve = 0.12

	var sky := Sky.new()
	sky.sky_material = sky_material

	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.8, 0.76, 0.62)
	environment.fog_light_energy = 0.75
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.22

## Спрямовує сонце так, щоб дошка й дисплей отримали тепле бічне світло.
func _configure_sun() -> void:
	var sun := get_parent().get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun == null:
		return

	_sun = sun
	sun.rotation_degrees = Vector3(-47.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 28.0

## Створює велике поле з процедурним забарвленням і рядами культур.
func _build_ground() -> void:
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(field_size, field_size)
	ground_mesh.subdivide_width = 2
	ground_mesh.subdivide_depth = 2

	var ground := _add_mesh(
		ground_mesh,
		_ground_material,
		Vector3(0.0, GROUND_Y, 0.0)
	)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Розставляє пологі пагорби за дошкою та по краях сцени.
func _build_hills() -> void:
	var hill_mesh := SphereMesh.new()
	hill_mesh.radius = 1.0
	hill_mesh.height = 2.0
	hill_mesh.radial_segments = 16
	hill_mesh.rings = 6

	var hills := [
		{"pos": Vector3(-17.0, GROUND_Y, -23.0), "scale": Vector3(16.0, 5.2, 9.0), "mat": 0},
		{"pos": Vector3(10.0, GROUND_Y, -27.0), "scale": Vector3(20.0, 6.4, 11.0), "mat": 1},
		{"pos": Vector3(-4.0, GROUND_Y, -35.0), "scale": Vector3(25.0, 7.8, 12.0), "mat": 2},
		{"pos": Vector3(25.0, GROUND_Y, -34.0), "scale": Vector3(17.0, 6.8, 10.0), "mat": 0},
		{"pos": Vector3(-30.0, GROUND_Y, -38.0), "scale": Vector3(22.0, 8.5, 12.0), "mat": 1},
	]

	for hill in hills:
		_add_mesh(
			hill_mesh,
			_hill_materials[int(hill["mat"])],
			hill["pos"] as Vector3,
			Vector3.ZERO,
			hill["scale"] as Vector3
		).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Додає далекі гори-силуети, які розчиняються у серпанку.
func _build_mountains() -> void:
	var mountain_mesh := CylinderMesh.new()
	mountain_mesh.top_radius = 0.0
	mountain_mesh.bottom_radius = 1.0
	mountain_mesh.height = 2.0
	mountain_mesh.radial_segments = 7
	mountain_mesh.rings = 2

	var mountains := [
		{"pos": Vector3(-37.0, GROUND_Y, -56.0), "scale": Vector3(13.0, 14.0, 12.0)},
		{"pos": Vector3(-18.0, GROUND_Y, -62.0), "scale": Vector3(18.0, 19.0, 16.0)},
		{"pos": Vector3(4.0, GROUND_Y, -65.0), "scale": Vector3(16.0, 16.0, 14.0)},
		{"pos": Vector3(29.0, GROUND_Y, -58.0), "scale": Vector3(15.0, 18.0, 13.0)},
		{"pos": Vector3(46.0, GROUND_Y, -64.0), "scale": Vector3(20.0, 15.0, 16.0)},
	]

	for mountain in mountains:
		_add_mesh(
			mountain_mesh,
			_mountain_material,
			mountain["pos"] as Vector3,
			Vector3.ZERO,
			mountain["scale"] as Vector3
		).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Висаджує змішані хвойні та листяні дерева навколо ігрового поля.
func _build_trees() -> void:
	for index in tree_count:
		var side := 1.0 if index % 2 == 0 else -1.0
		var x := side * _rng.randf_range(4.2, 12.5)
		var z := _rng.randf_range(-17.0, -2.8)
		if index % 5 == 4:
			x = _rng.randf_range(-8.5, 8.5)
			z = _rng.randf_range(-18.0, -11.5)

		var position := Vector3(x, GROUND_Y, z)
		var scale_factor := _rng.randf_range(0.85, 1.45)
		_add_tree(position, scale_factor, _rng.randf() < 0.48)

## Створює одне дерево зі стовбуром і хвойною або округлою кроною.
func _add_tree(position: Vector3, scale_factor: float, conifer: bool) -> void:
	var tree := Node3D.new()
	tree.position = position
	tree.rotation.y = _rng.randf_range(0.0, TAU)
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.1
	trunk_mesh.bottom_radius = 0.16
	trunk_mesh.height = 1.2
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	_add_mesh(trunk_mesh, _trunk_material, Vector3(0.0, 0.6, 0.0), Vector3.ZERO, Vector3.ONE, tree)

	if conifer:
		_build_pine_crown(tree)
	else:
		_build_round_crown(tree)

## Додає яруси конусів для хвойного дерева.
func _build_pine_crown(tree: Node3D) -> void:
	var material := _pine_materials[_rng.randi_range(0, _pine_materials.size() - 1)]
	var tiers := [
		{"radius": 0.86, "height": 1.45, "y": 1.45, "scale": 1.0},
		{"radius": 0.7, "height": 1.25, "y": 2.2, "scale": 0.82},
		{"radius": 0.52, "height": 1.0, "y": 2.9, "scale": 0.62},
	]

	for tier in tiers:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = float(tier["radius"])
		cone.height = float(tier["height"])
		cone.radial_segments = 7
		cone.rings = 1
		var scale_factor := float(tier["scale"])
		_add_mesh(
			cone,
			material,
			Vector3(0.0, float(tier["y"]), 0.0),
			Vector3.ZERO,
			Vector3(scale_factor, 1.0, scale_factor),
			tree
		)

## Додає кілька низькополігональних куль для листяної крони.
func _build_round_crown(tree: Node3D) -> void:
	var material := _foliage_materials[_rng.randi_range(0, _foliage_materials.size() - 1)]
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 2.0
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 5

	var blobs := [
		{"pos": Vector3(0.0, 2.0, 0.0), "scale": Vector3(1.15, 1.05, 1.05)},
		{"pos": Vector3(0.52, 1.72, 0.14), "scale": Vector3(0.72, 0.66, 0.7)},
		{"pos": Vector3(-0.42, 1.82, -0.22), "scale": Vector3(0.66, 0.7, 0.62)},
	]

	for blob in blobs:
		_add_mesh(
			crown_mesh,
			material,
			blob["pos"] as Vector3,
			Vector3.ZERO,
			blob["scale"] as Vector3,
			tree
		)

## Ставить дерев'яну огорожу навколо задньої частини дошки.
func _build_fence() -> void:
	for side in [-1.0, 1.0]:
		_build_fence_line(
			Vector3(side * 3.05, GROUND_Y, -2.45),
			Vector3(0.0, 0.0, 1.0),
			5,
			0.76
		)

	_build_fence_line(
		Vector3(-3.05, GROUND_Y, -2.45),
		Vector3(1.0, 0.0, 0.0),
		8,
		0.76
	)

## Створює один ряд стовпчиків і двох горизонтальних рейок.
func _build_fence_line(start: Vector3, direction: Vector3, segments: int, spacing: float) -> void:
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.12, 0.72, 0.12)

	var along_x := absf(direction.x) > 0.5
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(spacing, 0.075, 0.06) if along_x else Vector3(0.06, 0.075, spacing)

	for index in segments + 1:
		var offset := direction * (spacing * index)
		_add_mesh(post_mesh, _wood_material, start + offset + Vector3.UP * 0.36)

	for index in segments:
		var offset := direction * (spacing * (index + 0.5))
		for height in [0.25, 0.52]:
			_add_mesh(
				rail_mesh,
				_wood_material,
				start + offset + Vector3.UP * float(height)
			)

## Будує червоний амбар із двосхилим дахом і темними дверима.
func _build_barn() -> void:
	var barn := Node3D.new()
	barn.position = Vector3(-9.5, GROUND_Y, -14.0)
	barn.rotation.y = deg_to_rad(18.0)
	add_child(barn)

	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(3.8, 2.4, 3.0)
	_add_mesh(body_mesh, _barn_material, Vector3(0.0, 1.2, 0.0), Vector3.ZERO, Vector3.ONE, barn)

	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(4.3, 1.25, 3.35)
	_add_mesh(roof_mesh, _roof_material, Vector3(0.0, 3.02, 0.0), Vector3.ZERO, Vector3.ONE, barn)

	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(0.92, 1.65, 0.08)
	_add_mesh(door_mesh, _roof_material, Vector3(0.0, 0.82, 1.53), Vector3.ZERO, Vector3.ONE, barn)

	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(1.16, 0.1, 0.1)
	_add_mesh(trim_mesh, _trim_material, Vector3(0.0, 1.72, 1.56), Vector3.ZERO, Vector3.ONE, barn)

## Будує вітряк із рухомими лопатями.
func _build_windmill() -> void:
	var windmill := Node3D.new()
	windmill.position = Vector3(10.0, GROUND_Y, -15.5)
	windmill.rotation.y = deg_to_rad(-22.0)
	add_child(windmill)

	var tower_mesh := CylinderMesh.new()
	tower_mesh.top_radius = 0.42
	tower_mesh.bottom_radius = 0.82
	tower_mesh.height = 3.8
	tower_mesh.radial_segments = 8
	tower_mesh.rings = 1
	_add_mesh(tower_mesh, _windmill_material, Vector3(0.0, 1.9, 0.0), Vector3.ZERO, Vector3.ONE, windmill)

	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.0
	cap_mesh.bottom_radius = 0.62
	cap_mesh.height = 0.85
	cap_mesh.radial_segments = 8
	cap_mesh.rings = 1
	_add_mesh(cap_mesh, _roof_material, Vector3(0.0, 4.18, 0.0), Vector3.ZERO, Vector3.ONE, windmill)

	_windmill_blades = Node3D.new()
	_windmill_blades.position = Vector3(0.0, 3.95, 0.64)
	windmill.add_child(_windmill_blades)

	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.15, 1.9, 0.05)
	var blade_material := _create_material(Color(0.31, 0.19, 0.1), 0.9)

	for index in 4:
		var pivot := Node3D.new()
		pivot.rotation.z = index * PI * 0.5
		_windmill_blades.add_child(pivot)
		_add_mesh(
			blade_mesh,
			blade_material,
			Vector3(0.0, 0.92, 0.0),
			Vector3.ZERO,
			Vector3.ONE,
			pivot
		)

	var hub_mesh := SphereMesh.new()
	hub_mesh.radius = 0.16
	hub_mesh.height = 0.32
	hub_mesh.radial_segments = 8
	hub_mesh.rings = 4
	_add_mesh(hub_mesh, _roof_material, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _windmill_blades)

## Розкидає кілька теплих хмар у небі над далекими пагорбами.
func _build_clouds() -> void:
	_cloud_layer = Node3D.new()
	_cloud_layer.name = "Clouds"
	add_child(_cloud_layer)

	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 2.0
	cloud_mesh.radial_segments = 10
	cloud_mesh.rings = 5

	for cloud_index in 8:
		var cloud := Node3D.new()
		cloud.position = Vector3(
			_rng.randf_range(-34.0, 34.0),
			_rng.randf_range(7.0, 11.5),
			_rng.randf_range(-54.0, -34.0)
		)
		cloud.rotation.y = _rng.randf_range(0.0, TAU)
		_cloud_layer.add_child(cloud)

		var blob_count := _rng.randi_range(3, 5)
		for blob_index in blob_count:
			_add_mesh(
				cloud_mesh,
				_cloud_material,
				Vector3(
					(blob_index - (blob_count - 1) * 0.5) * _rng.randf_range(1.9, 2.6),
					_rng.randf_range(-0.35, 0.35),
					_rng.randf_range(-0.4, 0.4)
				),
				Vector3.ZERO,
				Vector3(
					_rng.randf_range(2.2, 3.5),
					_rng.randf_range(0.75, 1.25),
					_rng.randf_range(1.2, 1.9)
				),
				cloud
			).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Створює зорі та місяць, приховані вдень.
func _build_night_layer() -> void:
	_night_layer = Node3D.new()
	_night_layer.name = "NightSky"
	add_child(_night_layer)

	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.16
	star_mesh.height = 0.32
	star_mesh.radial_segments = 4
	star_mesh.rings = 2

	var star_material := _create_material(Color(0.82, 0.9, 1.0), 1.0)
	star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.mesh = star_mesh
	stars.instance_count = 190

	for star_index in stars.instance_count:
		var star_transform := Transform3D()
		star_transform.origin = Vector3(
			_rng.randf_range(-72.0, 72.0),
			_rng.randf_range(5.0, 38.0),
			_rng.randf_range(-92.0, -44.0)
		)
		var star_scale := _rng.randf_range(0.35, 1.2)
		star_transform.basis = Basis.IDENTITY.scaled(Vector3.ONE * star_scale)
		stars.set_instance_transform(star_index, star_transform)

	var star_field := MultiMeshInstance3D.new()
	star_field.name = "Stars"
	star_field.multimesh = stars
	star_field.material_override = star_material
	star_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_night_layer.add_child(star_field)

	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 2.1
	moon_mesh.height = 4.2
	moon_mesh.radial_segments = 24
	moon_mesh.rings = 12

	var moon_material := _create_material(Color(0.92, 0.95, 1.0), 1.0)
	moon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var moon := _add_mesh(
		moon_mesh,
		moon_material,
		Vector3(22.0, 23.0, -56.0),
		Vector3.ZERO,
		Vector3.ONE,
		_night_layer
	)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = 3.4
	halo_mesh.height = 6.8
	halo_mesh.radial_segments = 24
	halo_mesh.rings = 12

	var halo_material := StandardMaterial3D.new()
	halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	halo_material.albedo_color = Color(0.42, 0.56, 1.0, 0.09)
	var halo := _add_mesh(
		halo_mesh,
		halo_material,
		Vector3(22.0, 23.0, -56.0),
		Vector3.ZERO,
		Vector3.ONE,
		_night_layer
	)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_night_layer.visible = false

## Перемикає денне та нічне оточення, зберігаючи все інше без змін.
func set_night(enabled: bool) -> void:
	if _night_layer:
		_night_layer.visible = enabled
	if _cloud_layer:
		_cloud_layer.visible = not enabled

	if _sky_material:
		if enabled:
			_sky_material.sky_top_color = Color(0.012, 0.025, 0.105)
			_sky_material.sky_horizon_color = Color(0.11, 0.18, 0.34)
			_sky_material.ground_bottom_color = Color(0.008, 0.014, 0.03)
			_sky_material.ground_horizon_color = Color(0.055, 0.08, 0.15)
			_sky_material.ground_energy_multiplier = 0.3
			_sky_material.sky_energy_multiplier = 0.75
		else:
			_sky_material.sky_top_color = Color(0.17, 0.39, 0.68)
			_sky_material.sky_horizon_color = Color(0.98, 0.73, 0.47)
			_sky_material.ground_bottom_color = Color(0.11, 0.2, 0.1)
			_sky_material.ground_horizon_color = Color(0.61, 0.56, 0.38)
			_sky_material.ground_energy_multiplier = 0.5
			_sky_material.sky_energy_multiplier = 1.1

	if _world_environment and _world_environment.environment:
		var environment := _world_environment.environment
		environment.ambient_light_energy = 0.24 if enabled else 0.62
		environment.fog_light_color = (
			Color(0.055, 0.08, 0.16) if enabled else Color(0.8, 0.76, 0.62)
		)
		environment.fog_light_energy = 0.42 if enabled else 0.75
		environment.fog_density = 0.009 if enabled else 0.006
		environment.fog_sky_affect = 0.4 if enabled else 0.22

	if _sun:
		_sun.light_color = (
			Color(0.45, 0.58, 0.95) if enabled else Color(1.0, 0.86, 0.68)
		)
		_sun.light_energy = 0.55 if enabled else 1.35

## Створює простий матовий матеріал заданого кольору.
func _create_material(color: Color, roughness: float) -> StandardMaterial3D:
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
