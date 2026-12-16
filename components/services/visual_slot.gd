extends Node3D
class_name VisualSlot

@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var launch_marker: Marker3D = _get_or_create_launch_marker()

var current_model: Node3D
var anim_player: AnimationPlayer

## Завантажує 3D-модель, центрує точку вильоту та запускає анімацію Idle.
func load_model(model_scene: PackedScene) -> void:
	clear()

	if model_scene == null:
		return
		
	current_model = model_scene.instantiate() as Node3D
	add_child(current_model)

	_center_launch_marker(current_model)

	# Шукаємо AnimationPlayer всередині завантаженої моделі
	anim_player = _find_animation_player(current_model)
	play_animation("Idle")

## Видаляє поточну модель та скидає посилання на аніматор.
func clear() -> void:
	if current_model:
		current_model.queue_free()
		current_model = null
		anim_player = null

## Відтворює анімацію за назвою; restart=true починає її з першого кадру.
func play_animation(anim_name: String, restart: bool = false) -> void:
	if anim_player and anim_player.has_animation(anim_name):
		if restart:
			anim_player.stop()
		anim_player.play(anim_name)

## Задає швидкість відтворення анімації, щоб кроки відповідали руху.
func set_animation_speed_scale(value: float) -> void:
	if anim_player:
		anim_player.speed_scale = maxf(value, 0.01)

## Повертає тривалість анімації в секундах (0.0, якщо анімації немає).
func get_animation_length(anim_name: String) -> float:
	if anim_player and anim_player.has_animation(anim_name):
		return anim_player.get_animation(anim_name).length
	return 0.0

## Відтворює аудіопотік через AudioStreamPlayer3D з опційним пітчем і гучністю.
func play_sound(stream: AudioStream, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if stream and audio_player:
		audio_player.stream = stream
		audio_player.pitch_scale = pitch
		audio_player.volume_db = volume_db
		audio_player.play()

## Повертає точну точку вильоту снаряда (маркер або позицію вузла).
func get_launch_position() -> Vector3:
	if launch_marker:
		return launch_marker.global_position
	return global_position # Fallback, якщо маркер не налаштовано

## Знаходить маркер вильоту або створює новий, якщо його немає.
func _get_or_create_launch_marker() -> Marker3D:
	var marker := get_node_or_null("Marker3D") as Marker3D
	if marker == null:
		marker = Marker3D.new()
		marker.name = "Marker3D"
		add_child(marker)

	return marker

## Розміщує маркер вильоту в центрі габаритів моделі.
func _center_launch_marker(model: Node3D) -> void:
	if launch_marker == null:
		return

	var bounds := _get_model_bounds(model)
	if bounds.size == Vector3.ZERO:
		return

	launch_marker.global_position = bounds.get_center()

## Рекурсивно обчислює об'єднані габарити всіх мешів у вузлі.
func _get_model_bounds(node: Node) -> AABB:
	var result := AABB()
	var has_bounds := false

	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		result = mesh_instance.global_transform * mesh_instance.get_aabb()
		has_bounds = true

	for child in node.get_children():
		var child_bounds := _get_model_bounds(child)
		if child_bounds.size == Vector3.ZERO:
			continue

		if has_bounds:
			result = result.merge(child_bounds)
		else:
			result = child_bounds
			has_bounds = true

	return result

## Рекурсивно шукає AnimationPlayer у дереві вузла.
func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
		
	for child in node.get_children():
		var found = _find_animation_player(child)
		if found:
			return found
			
	return null
