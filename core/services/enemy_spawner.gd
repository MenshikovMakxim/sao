extends Node
class_name EnemySpawner

signal wave_started(wave_number: int, is_flag_wave: bool)
signal all_waves_completed

@export var base_enemy_scene: PackedScene
@export var enemy_data: EnemyData

@export_category("Темп гри")
@export var total_waves: int = 10
@export var initial_delay: float = 10.0     # Час на посадку перших соняшників/горохострілів
@export var time_between_waves: float = 15.0

var _row_selector: WeightedRowSelector
var _board: GameBoard
var _current_wave: int = 0
var _active_enemies_count: int = 0
var _started: bool = false
var _completed: bool = false
var _enemy_count_scale: float = 1.0

## Прив'язує спавнер до дошки та готує розподіл ворогів по рядках.
func setup(board: GameBoard) -> void:
	_board = board
	_row_selector = WeightedRowSelector.new(_board.data.grid_size.y)

## Застосовує параметри вибраного рівня до майбутніх хвиль.
func apply_level(level: LevelData) -> void:
	if level == null:
		return

	total_waves = level.total_waves
	initial_delay = level.initial_delay
	time_between_waves = level.time_between_waves
	_enemy_count_scale = maxf(level.enemy_count_scale, 0.1)

## Запускає автоматичні хвилі після початкової затримки.
func start_level() -> void:
	if _started or _board == null:
		return

	_started = true
	await get_tree().create_timer(initial_delay).timeout
	_next_wave()

## Створює ворога заданого типу в клітинці та реєструє його на дошці.
func spawn_enemy(coords: Vector2i, data: EnemyData) -> EnemyBase:
	if data == null or _board == null or base_enemy_scene == null:
		return null
	if not _board.data.is_valid_coords(coords):
		return null

	var enemy := base_enemy_scene.instantiate() as EnemyBase
	if enemy == null:
		return null

	add_child(enemy)
	_active_enemies_count += 1
	enemy.tree_exited.connect(_on_enemy_removed)

	var api := _board.create_api_for_enemy(enemy)
	enemy.initialize(data, api, coords)
	return enemy

## Запускає наступну хвилю та розраховує її складність.
func _next_wave() -> void:
	if _board == null or _row_selector == null:
		return

	_current_wave += 1
	if _current_wave > total_waves:
		return

	if enemy_data == null:
		printerr("EnemySpawner: не призначено enemy_data для автоматичних хвиль!")
		return

	var is_big_wave := _current_wave % 5 == 0
	wave_started.emit(_current_wave, is_big_wave)
	Sfx.play_ui("wave_start", 0.9 if is_big_wave else 1.0, 0.0 if is_big_wave else -3.0)

	# Проста формула наростання складності: від 1 ворога на старті до натовпу в кінці
	var enemies_to_spawn := maxi(1, int(round((1.0 + _current_wave * 0.8) * _enemy_count_scale)))
	if is_big_wave:
		enemies_to_spawn += 3

	_spawn_wave_batch(enemies_to_spawn, is_big_wave)

## Спавнить усіх ворогів хвилі з інтервалом і планує наступну хвилю.
func _spawn_wave_batch(count: int, is_big_wave: bool) -> void:
	var spawn_interval := 0.6 if is_big_wave else 1.5

	for i in range(count):
		var row := _row_selector.pick_row()
		var spawn_coords := Vector2i(_board.data.grid_size.x - 1, row)
		spawn_enemy(spawn_coords, enemy_data)

		if i < count - 1:
			await get_tree().create_timer(spawn_interval).timeout

	if _current_wave < total_waves:
		await get_tree().create_timer(time_between_waves).timeout
		_next_wave()

## Зменшує лічильник живих ворогів і повідомляє про завершення всіх хвиль.
func _on_enemy_removed() -> void:
	_active_enemies_count = maxi(_active_enemies_count - 1, 0)

	if _completed:
		return

	# Якщо всі хвилі вийшли і останній ворог на столі знищений — перемога!
	if _current_wave >= total_waves and _active_enemies_count <= 0:
		_completed = true
		all_waves_completed.emit()
		Sfx.play_ui("wave_complete", 1.0, -1.0)
