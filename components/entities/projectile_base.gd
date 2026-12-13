extends Node3D
class_name ProjectileBase

var data: ProjectileData
var board: GameBoard
var direction: Vector3 = Vector3.FORWARD

## Налаштовує снаряд: дані, дошку, стартову позицію та напрямок польоту.
func setup(proj_data: ProjectileData, my_board: GameBoard, start_pos: Vector3, face_dir: Vector2i):
	data = proj_data
	board = my_board
	global_position = start_pos

	# Перетворюємо напрямок на сітці (Vector2i) у 3D вектор (Vector3)
	direction = Vector3(face_dir.x, 0, face_dir.y).normalized()

	# Завантажуємо візуал
	if data.visual_scene:
		add_child(data.visual_scene.instantiate())

## Рухає снаряд, перевіряє вихід за межі дошки та влучання у ворога.
func _process(delta: float):
	if data == null or board == null:
		return

	# 1. Фізично летимо вперед
	var previous_position := global_position
	global_position += direction * data.speed * delta

	# 2. Перевіряємо весь пройдений за кадр відрізок, щоб не проскочити ворога
	var target := _find_target_between(previous_position, global_position)
	if target != null:
		impact(target)
		return

	# 3. Якщо вилетіли за межі столу - видаляємося (щоб не засмічувати пам'ять)
	var current_cell = board.get_cell_from_global(global_position)
	if current_cell == Vector2i(-1, -1):
		queue_free()

## Знаходить найближчого наземного ворога, якого перетинає відрізок польоту.
func _find_target_between(from: Vector3, to: Vector3) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	var forward := direction.normalized()

	for x in board.data.grid_size.x:
		for y in board.data.grid_size.y:
			var board_cell := board.data.get_cell(Vector2i(x, y))
			if board_cell == null:
				continue

			for enemy in board_cell.get_all_enemies(Types.CombatLayer.GROUND):
				if not is_instance_valid(enemy):
					continue

				var enemy_position := enemy.global_position
				if (enemy_position - from).dot(forward) < -data.hit_distance:
					continue

				var closest := Geometry3D.get_closest_point_to_segment(enemy_position, from, to)
				var offset := Vector2(
					enemy_position.x - closest.x,
					enemy_position.z - closest.z
				)
				if offset.length() > data.hit_distance:
					continue

				var distance := from.distance_to(closest)
				if distance < best_distance:
					best_distance = distance
					best = enemy

	return best

## Завдає шкоди цілі, спавнить ефект влучання та знищує снаряд.
func impact(target: Node3D):
	# Завдаємо шкоди через HealthComponent
	if target.has_node("HealthComponent"):
		target.get_node("HealthComponent").take_damage(data.damage)

	Sfx.play_world("projectile_impact", global_position, randf_range(0.95, 1.05), -5.0)

	# Спавнимо ефект вибуху горошини (якщо він є)
	if data.impact_fx_scene:
		var fx = data.impact_fx_scene.instantiate()
		board.get_parent().add_child(fx)
		fx.global_position = global_position

	queue_free()
