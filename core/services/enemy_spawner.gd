extends Node
class_name EnemySpawner

signal wave_started(wave_number: int, is_flag_wave: bool)
signal all_waves_completed
signal enemy_reached_end(enemy: EnemyBase)
signal enemy_spawned(enemy: EnemyBase)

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
var _stopped: bool = false
var _enemy_count_scale: float = 1.0
var _fast_enemy_chance: float = 0.0
var _fast_enemy_speed_multiplier: float = 1.0
var _lane_change_chance: float = 0.0
var _lane_change_max_per_enemy: int = 1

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
	_fast_enemy_chance = clampf(level.fast_enemy_chance, 0.0, 1.0)
	_fast_enemy_speed_multiplier = maxf(level.fast_enemy_speed_multiplier, 1.0)
	_lane_change_chance = clampf(level.lane_change_chance, 0.0, 1.0)
	_lane_change_max_per_enemy = maxi(level.lane_change_max_per_enemy, 0)

## Запускає автоматичні хвилі після початкової затримки.
func start_level() -> void:
	if _started or _stopped or _board == null:
		return

	_started = true
	await get_tree().create_timer(initial_delay).timeout
	_next_wave()

## Зупиняє подальший спавн хвиль.
func stop() -> void:
	_stopped = true

## Створює ворога заданого типу в клітинці та реєструє його на дошці.
func spawn_enemy(coords: Vector2i, data: EnemyData, speed_multiplier: float = 1.0, max_lane_changes: int = 0) -> EnemyBase:
	if _stopped or data == null or _board == null or base_enemy_scene == null:
		return null
	if not _board.data.is_valid_coords(coords):
		return null

	var enemy := base_enemy_scene.instantiate() as EnemyBase
	if enemy == null:
		return null

	add_child(enemy)
	_active_enemies_count += 1
	enemy.tree_exited.connect(_on_enemy_removed)
	enemy.reached_board_end.connect(_on_enemy_reached_end)

	var api := _board.create_api_for_enemy(enemy)
	enemy.initialize(data, api, coords)
	enemy.configure_movement(speed_multiplier, max_lane_changes)
	enemy_spawned.emit(enemy)
	return enemy

## Запускає наступну хвилю та розраховує її складність.
func _next_wave() -> void:
	if _stopped or _board == null or _row_selector == null:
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
		if _stopped:
			return

		var row := _row_selector.pick_row()
		var spawn_coords := Vector2i(_board.data.grid_size.x - 1, row)
		var speed_multiplier := 1.0
		if _fast_enemy_chance > 0.0 and randf() < _fast_enemy_chance:
			speed_multiplier = _fast_enemy_speed_multiplier

		var max_lane_changes := 0
		if _lane_change_chance > 0.0 and randf() < _lane_change_chance:
			max_lane_changes = _lane_change_max_per_enemy

		spawn_enemy(spawn_coords, enemy_data, speed_multiplier, max_lane_changes)

		if i < count - 1:
			await get_tree().create_timer(spawn_interval).timeout

	if _stopped:
		return

	if _current_wave < total_waves:
		await get_tree().create_timer(time_between_waves).timeout
		if not _stopped:
			_next_wave()

## Зменшує лічильник живих ворогів і повідомляє про завершення всіх хвиль.
func _on_enemy_removed() -> void:
	_active_enemies_count = maxi(_active_enemies_count - 1, 0)

	if _completed or _stopped:
		return

	# Якщо всі хвилі вийшли і останній ворог на столі знищений — перемога!
	if _current_wave >= total_waves and _active_enemies_count <= 0:
		_completed = true
		all_waves_completed.emit()
		Sfx.play_ui("wave_complete", 1.0, -1.0)

## Повідомляє дошці, що ворог дійшов до краю, і зупиняє наступні хвилі.
func _on_enemy_reached_end(enemy: EnemyBase) -> void:
	if _stopped or _completed:
		return

	_stopped = true
	enemy_reached_end.emit(enemy)
