extends EnemyBehavior
class_name MeleeAttackBehavior

const ATTACK_ANIMATION := "Attack"
const WALK_ANIMATION := "Walk"

var _timer: Timer
var _attacking: bool = false

## Створює таймер атак на основі конфігурації.
func _on_setup() -> void:
	var cfg := config as MeleeAttackConfig
	if cfg == null:
		return

	_timer = Timer.new()
	_timer.wait_time = maxf(cfg.attack_rate, 0.01)
	_timer.timeout.connect(_on_attack_tick)
	add_child(_timer)

## Стежить за рослиною попереду та перемикає режим атаки в межах дистанції.
func _process(_delta: float) -> void:
	if enemy == null:
		return

	var can_attack := _is_in_range(enemy.get_plant_ahead())
	if can_attack != _attacking:
		_set_attacking(can_attack)

## Вмикає або вимикає гризіння рослини та блокування руху.
func _set_attacking(value: bool) -> void:
	_attacking = value
	enemy.set_movement_locked(value)

	if enemy.visual_slot:
		enemy.visual_slot.play_animation(ATTACK_ANIMATION if value else WALK_ANIMATION)

	if _timer == null:
		return

	if value:
		_on_attack_tick()
		_timer.start()
	else:
		_timer.stop()

## Завдає шкоди рослині попереду, якщо вона в межах дистанції атаки.
func _on_attack_tick() -> void:
	if enemy == null:
		return

	var plant := enemy.get_plant_ahead()
	if not _is_in_range(plant):
		return

	var cfg := config as MeleeAttackConfig
	if cfg == null or plant.health == null:
		return

	plant.health.take_damage(cfg.damage)

	if enemy.visual_slot:
		enemy.visual_slot.play_sound(Sfx.get_stream("enemy_attack"), randf_range(0.9, 1.1), -8.0)

## Перевіряє, чи рослина перебуває в межах дистанції атаки.
func _is_in_range(plant: PlantBase) -> bool:
	if not is_instance_valid(plant):
		return false

	var cfg := config as MeleeAttackConfig
	if cfg == null:
		return false

	var offset := Vector2(
		plant.global_position.x - enemy.global_position.x,
		plant.global_position.z - enemy.global_position.z
	)
	return offset.length() <= cfg.attack_range
