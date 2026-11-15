extends PlantBehavior
class_name ResourceGeneratorBehavior

var _timer: Timer

## Створює та запускає таймер генерації ресурсу з конфігурації.
func _on_setup() -> void:
	var cfg := config as ResourceGenConfig
	if cfg == null:
		return

	_timer = Timer.new()
	_timer.wait_time = maxf(cfg.interval, 0.01)
	_timer.timeout.connect(_generate)
	add_child(_timer)
	_timer.start()

## Запускає або зупиняє генерацію ресурсу.
func set_active(active: bool) -> void:
	if _timer == null:
		return
	if active:
		_timer.start()
	else:
		_timer.stop()

## Видає ресурс через контракт світу в позиції рослини.
func _generate() -> void:
	var cfg := config as ResourceGenConfig
	if cfg == null or world == null:
		return
	if world.spawn_resource.is_valid():
		world.spawn_resource.call(plant.global_position, cfg.amount)
