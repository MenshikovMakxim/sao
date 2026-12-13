extends Node3D
class_name DisplayDiorama

const SHOOTER_SCENE: PackedScene = preload("res://characters/plants/tscn/shooter.tscn")
const ORK_SCENE: PackedScene = preload("res://characters/enemies/tscn/ork.tscn")

## Розставляє героїв меню та запускає їхні анімації.
func _ready() -> void:
	_spawn_character(SHOOTER_SCENE, Vector3(-1.42, -1.04, 0.55), -90.0, 3.6, "Idle", 0.9)
	_spawn_character(ORK_SCENE, Vector3(1.42, -1.05, 0.42), 90.0, 2.5, "Walk", 0.7)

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
