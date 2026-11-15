extends Node
class_name PlantSpawner

@export var base_plant_scene: PackedScene
@export var plants_container_path: NodePath

## Спавнить рослину з даними та контрактом світу, повертає її або null.
func spawn(plant_data: PlantData, spawn_pos: Vector3, api: PlantWorldAPI) -> PlantBase:
	if plant_data == null:
		return null

	var scene := base_plant_scene
	if scene == null:
		scene = Globals.PLANT_BASE_SCENE
	if scene == null:
		return null

	var plant := scene.instantiate() as PlantBase
	if plant == null:
		return null

	_get_container().add_child(plant)
	plant.global_position = spawn_pos
	plant.initialize(plant_data, api)
	return plant

## Повертає контейнер для рослин (за шляхом або батьківський вузол).
func _get_container() -> Node:
	if plants_container_path != NodePath():
		var container := get_node_or_null(plants_container_path)
		if container:
			return container
	return get_parent()
