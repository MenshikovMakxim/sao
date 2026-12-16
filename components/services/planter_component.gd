extends Node
class_name PlanterComponent

signal cooldown_started(duration: float)
signal cooldown_finished
signal selected_plant_changed(plant_id: String)

@export var raycast: RayCast3D
@export var selected_plant_id: String = "test_plant"
@export var fallback_cooldown: float = 1.5

var _cooldown_remaining: float = 0.0
var _cooldown_duration: float = 0.0

## Відліковує час перезарядки та повідомляє про її завершення.
func _process(delta: float) -> void:
	if _cooldown_remaining <= 0.0:
		return

	_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
	if is_zero_approx(_cooldown_remaining):
		_cooldown_remaining = 0.0
		cooldown_finished.emit()

## Змінює активну рослину для наступних посадок.
func select_plant(seed_id: String) -> void:
	if seed_id.is_empty() or seed_id == selected_plant_id:
		return

	selected_plant_id = seed_id
	selected_plant_changed.emit(selected_plant_id)

## Повертає true, якщо зараз триває перезарядка.
func is_on_cooldown() -> bool:
	return _cooldown_remaining > 0.0

## Повертає залишок перезарядки в секундах.
func get_cooldown_remaining() -> float:
	return _cooldown_remaining

## Повертає повну тривалість поточної перезарядки.
func get_cooldown_duration() -> float:
	return _cooldown_duration

## Повертає частку відновлення від 0.0 до 1.0.
func get_cooldown_ratio() -> float:
	if _cooldown_duration <= 0.0:
		return 1.0
	return clampf(1.0 - _cooldown_remaining / _cooldown_duration, 0.0, 1.0)

## Повертає дошку під променем або null, якщо влучання немає.
func _get_valid_board() -> GameBoard:
	raycast.force_raycast_update()

	if not raycast.is_colliding():
		return null

	var collider = raycast.get_collider()
	if collider is GameBoard:
		return collider as GameBoard

	return null

## Садить насінину в клітинку під променем, якщо перезарядка завершена.
func try_plant(seed_id: String = "") -> bool:
	if not seed_id.is_empty():
		select_plant(seed_id)

	if is_on_cooldown():
		return false

	var board := _get_valid_board()
	if board == null:
		return false

	var hit_point = raycast.get_collision_point()
	var cell = board.get_cell_from_global(hit_point)

	var planted := board.try_planting(cell, selected_plant_id)
	if planted:
		_start_cooldown()

	return planted

## Запускає перезарядку згідно з параметрами рівня або вибраної рослини.
func _start_cooldown() -> void:
	var level_override := Globals.current_level.planting_cooldown_override if Globals.current_level else 0.0
	var plant_data := Globals.get_plant(selected_plant_id)
	var duration := level_override if level_override > 0.0 else (plant_data.planting_cooldown if plant_data else fallback_cooldown)
	if duration <= 0.0:
		return

	_cooldown_duration = duration
	_cooldown_remaining = duration
	cooldown_started.emit(duration)
