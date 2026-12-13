extends PlantBehavior
class_name RangedAttackBehavior

const ATTACK_DIRECTION := Vector2i(1, 0)
const ATTACK_ANIMATION := "Attack"
const IDLE_ANIMATION := "Idle"

var _timer: Timer
var _active: bool = false
var _cycle_id: int = 0

## Створює таймер атаки з інтервалом не коротшим за момент пострілу в анімації.
func _on_setup() -> void:
	var cfg := config as RangedAttackConfig
	if cfg == null:
		return

	_timer = Timer.new()
	_timer.wait_time = maxf(cfg.rate, _get_fire_time() + 0.01)
	_timer.timeout.connect(_on_attack_tick)
	add_child(_timer)

## Автоматично вмикає атаку, коли з'являється ціль, і вимикає, коли ціль зникає.
func _process(_delta: float) -> void:
	if _active != has_target():
		set_active(not _active)

## Перевіряє, чи є ворог у лінії атаки на заданій дистанції.
func has_target() -> bool:
	var cfg := config as RangedAttackConfig
	if cfg == null or world == null:
		return false
	return world.check_enemy_line.call(cfg.range, Types.CombatLayer.GROUND)

## Перемикає стан атаки, анімацію та таймер пострілів.
func set_active(active: bool) -> void:
	if _active == active:
		return

	_active = active
	_cycle_id += 1

	if plant and plant.visual_slot and not active:
		plant.visual_slot.play_animation(IDLE_ANIMATION)

	if _timer == null:
		return

	if active:
		_start_attack_cycle()
		_timer.start()
	else:
		_timer.stop()

## Обробляє тік таймера: запускає новий цикл атаки, якщо ціль ще є.
func _on_attack_tick() -> void:
	if _active and has_target():
		_start_attack_cycle()

## Перезапускає кліп Attack і спавнить снаряд у заданій точці анімації.
func _start_attack_cycle() -> void:
	var cfg := config as RangedAttackConfig
	if cfg == null:
		return

	_cycle_id += 1
	var cycle := _cycle_id

	if plant and plant.visual_slot:
		plant.visual_slot.play_animation(ATTACK_ANIMATION, true)

	var fire_time := _get_fire_time()
	if fire_time > 0.0:
		await get_tree().create_timer(fire_time).timeout

	if cycle != _cycle_id or not _active or not is_inside_tree():
		return

	_spawn_projectile()

## Обчислює абсолютний час пострілу з довжини кліпу Attack і fire_time_ratio.
func _get_fire_time() -> float:
	var cfg := config as RangedAttackConfig
	if cfg == null:
		return 0.0

	var ratio := clampf(cfg.fire_time_ratio, 0.0, 1.0)
	if plant and plant.visual_slot:
		var length := plant.visual_slot.get_animation_length(ATTACK_ANIMATION)
		if length > 0.0:
			return length * ratio

	return 0.0

## Спавнить снаряд із поточної точки вильоту рослини.
func _spawn_projectile() -> void:
	var cfg := config as RangedAttackConfig
	if cfg == null or cfg.projectile_data == null or world == null:
		return
	if not world.spawn_projectile.is_valid():
		return

	var spawn_pos := plant.global_position
	if plant.visual_slot:
		spawn_pos = plant.visual_slot.get_launch_position()

	world.spawn_projectile.call(cfg.projectile_data, spawn_pos, ATTACK_DIRECTION)

	if plant.visual_slot:
		plant.visual_slot.play_sound(Sfx.get_stream("plant_shoot"), randf_range(0.95, 1.05), -6.0)
