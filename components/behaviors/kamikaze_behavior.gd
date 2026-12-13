extends EnemyBehavior
class_name KamikazeBehavior

var _sequence_started: bool = false

## Стежить за появою рослини в клітинці та запускає пікірування.
func _process(_delta: float) -> void:
	if enemy == null or _sequence_started:
		return

	if is_instance_valid(enemy.get_plant_in_cell()):
		_start_fall(enemy.cell)

## Бере обробку смерті на себе: падіння вперед і детонація.
func on_death() -> bool:
	var cfg := config as KamikazeConfig
	if cfg == null:
		return false

	if not _sequence_started:
		_start_fall(_get_death_impact_coords(cfg))

	return true

## Запускає падіння до землі та детонацію в заданій клітинці.
func _start_fall(impact_coords: Vector2i) -> void:
	if _sequence_started:
		return

	_sequence_started = true
	enemy.set_movement_locked(true)
	enemy.unregister_from_cell()

	enemy.play_death_animation()

	var cfg := config as KamikazeConfig
	var duration := cfg.fall_duration if cfg else 0.0
	var target_position := _get_ground_position(impact_coords)

	if duration > 0.0:
		var tween := create_tween()
		tween.tween_property(enemy, "global_position", target_position, duration)
		await tween.finished
	else:
		enemy.global_position = target_position

	_detonate(impact_coords)
	enemy.finalize_death()

## Повертає світову позицію центру клітинки на площині дошки.
func _get_ground_position(coords: Vector2i) -> Vector3:
	if world == null or not world.get_cell_world_pos.is_valid():
		return enemy.global_position
	return world.get_cell_world_pos.call(coords)

## Викликає детонацію через контракт світу.
func _detonate(coords: Vector2i) -> void:
	var cfg := config as KamikazeConfig
	if cfg == null or world == null:
		return

	if world.detonate_at.is_valid():
		world.detonate_at.call(coords, cfg.explosion_radius, cfg.damage, cfg.hit_air_targets)

	Sfx.play_world("explosion", enemy.global_position, randf_range(0.9, 1.05), 0.0)

## Обчислює клітинку падіння при збитті з урахуванням інерції.
func _get_death_impact_coords(cfg: KamikazeConfig) -> Vector2i:
	var direction := EnemyBase.MOVE_DIRECTION
	var coords := enemy.cell + direction * cfg.forward_cell_offset

	if world and world.is_valid_cell.is_valid() and not world.is_valid_cell.call(coords):
		return enemy.cell

	return coords
