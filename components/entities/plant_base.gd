extends Node3D
class_name PlantBase

const DEATH_ANIMATION := "death"
const SPAWN_GROW_DURATION := 0.35

@onready var visual_slot: VisualSlot = $VisualSlot
@onready var health: HealthComponent = $HealthComponent

var data: PlantData
var world_api: PlantWorldAPI

var _behaviors: Array[PlantBehavior] = []
var _is_dying: bool = false

## Ініціалізує рослину даними, здоров'ям, моделлю та модулями поведінки.
func initialize(p_data: PlantData, p_api: PlantWorldAPI) -> void:
	data = p_data
	world_api = p_api

	if health:
		health.set_max_hp(data.max_health)
		if not health.died.is_connected(_on_died):
			health.died.connect(_on_died)
		if not health.health_changed.is_connected(_on_health_changed):
			health.health_changed.connect(_on_health_changed)

	if visual_slot and data.visual_model:
		visual_slot.load_model(data.visual_model)
		visual_slot.play_animation("Idle")

	for behavior_config in data.behaviors:
		if behavior_config == null:
			continue

		var behavior := behavior_config.create_behavior()
		if behavior == null:
			continue

		add_child(behavior)
		behavior.setup(self, world_api, behavior_config)
		_behaviors.append(behavior)

	_play_spawn_growth()

## Анімує проростання рослини з нульового розміру до поточного.
func _play_spawn_growth() -> void:
	if visual_slot:
		visual_slot.play_sound(Sfx.get_stream("plant_spawn"), randf_range(0.95, 1.05), -4.0)

	var target_scale := scale
	scale = Vector3.ZERO

	var tween := create_tween()
	tween.tween_property(self, "scale", target_scale, SPAWN_GROW_DURATION) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)

## Повертає true, якщо хоч одна поведінка бачить ціль.
func has_target() -> bool:
	for behavior in _behaviors:
		if behavior.has_target():
			return true
	return false

## Передає всім поведінкам команду увімкнути або вимкнути активну фазу.
func set_attacking(active: bool) -> void:
	for behavior in _behaviors:
		behavior.set_active(active)

## Відтворює звук отримання шкоди, якщо рослина ще жива.
func _on_health_changed(current_hp: float, _max_hp: float) -> void:
	if _is_dying or current_hp <= 0.0:
		return

	Sfx.play_world("plant_hit", global_position, randf_range(0.9, 1.1), -4.0)

## Обробляє смерть: зупиняє поведінки, звільняє клітинку та програє анімацію.
func _on_died() -> void:
	if _is_dying:
		return
	_is_dying = true

	Sfx.play_world("plant_death", global_position, randf_range(0.9, 1.05), -2.0)

	for behavior in _behaviors:
		behavior.set_active(false)

	if world_api and world_api.destroy_self.is_valid():
		world_api.destroy_self.call()

	if visual_slot:
		var death_length := visual_slot.get_animation_length(DEATH_ANIMATION)
		if death_length > 0.0:
			visual_slot.play_animation(DEATH_ANIMATION)
			await get_tree().create_timer(death_length).timeout

	queue_free()
