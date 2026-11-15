extends Node3D
class_name EnemyBase


@onready var visual_slot: VisualSlot = $VisualSlot
@onready var health_component: HealthComponent = $HealthComponent

var data: EnemyData
var api: EnemyWorldAPI
var current_state: Types.States = Types.States.MOVING
var current_coords: Vector2i = Vector2i(-1, -1)
var move_dir: Vector2i = Vector2i(-1, 0) # Рух справа наліво по столу

var _attack_timer: float = 0.0
var _target_plant: PlantBase = null

func initialize(p_data: EnemyData, start_pos: Vector3, p_api: EnemyWorldAPI) -> void:
	data = p_data
	api = p_api
	
	# Ставимо на позицію з урахуванням висоти польоту (0 для землі, >0 для повітря)
	global_position = start_pos + Vector3(0.0, data.height_offset, 0.0)
	
	if health_component:
		health_component.setup(data.max_health)
		health_component.died.connect(_on_died)
		
	if visual_slot and data.visual_model:
		visual_slot.load_model(data.visual_model)
		visual_slot.play_animation("Walk") # Або "Fly" — можна назвати універсально "Move"
		
	_sync_board_cell()

func _process(delta: float) -> void:
	if current_state == Types.States.DEAD or data == null:
		return
		
	match current_state:
		Types.States.MOVING:
			_process_move(delta)
		Types.States.ATTACK:
			_process_attack(delta)

func _process_move(delta: float) -> void:
	# 1. Рухаємося вперед у локальних координатах столу
	global_position += Vector3(move_dir.x, 0.0, move_dir.y) * data.move_speed * delta
	_sync_board_cell()
	
	# 2. Перевіряємо, чи є ціль на поточній клітинці
	var plant = api.get_plant_at.call(current_coords) as PlantBase
	if is_instance_valid(plant):
		# Якщо це камікадзе, який дійшов до цілі — підриваємося одразу!
		if data.kamikaze_config != null and data.kamikaze_config.forward_cell_offset == 0:
			_trigger_kamikaze(current_coords)
		# Якщо це звичайний наземний ворог — зупиняємось і починаємо їсти
		elif data.combat_layer == Types.CombatLayer.GROUND:
			_target_plant = plant
			_enter_attack_state()
		# Летючий камікадзе, якщо не збитий, може пролетіти над низькою рослиною або атакувати високу

func _enter_attack_state() -> void:
	current_state = Types.States.ATTACK
	_attack_timer = 0.0
	if visual_slot:
		visual_slot.play_animation("Attack")

func _process_attack(delta: float) -> void:
	if not is_instance_valid(_target_plant):
		# Рослину з'їли або знищили — йдемо далі
		current_state = Types.States.MOVING
		if visual_slot:
			visual_slot.play_animation("Walk")
		return
		
	_attack_timer += delta
	if _attack_timer >= data.attack_rate:
		_attack_timer = 0.0
		_target_plant.health_component.take_damage(data.damage)

## Синхронізує положення ворога в масивах ground_enemies / air_enemies клітинки BoardCell
func _sync_board_cell() -> void:
	var new_coords = api.get_cell_from_world.call(global_position)
	if new_coords != current_coords:
		api.update_cell_registration.call(current_coords, new_coords, data.combat_layer)
		current_coords = new_coords

func _on_died() -> void:
	if current_state == Types.States.DEAD:
		return
	current_state = Types.States.DEAD
	
	# Одразу виписуємо ворога зі списку живих цілей на клітинці, щоб рослини перестали по ньому стріляти
	api.update_cell_registration.call(current_coords, Vector2i(-1, -1), data.combat_layer)
	
	# Якщо це камікадзе — запускаємо падіння на наступну клітинку та вибух
	if data.kamikaze_config != null:
		await _trigger_kamikaze(current_coords)
	else:
		# Звичайна смерть піхотинця
		if visual_slot:
			visual_slot.play_animation("Death")
			await get_tree().create_timer(0.6).timeout
		queue_free()

func _trigger_kamikaze(from_coords: Vector2i) -> void:
	current_state = Types.States.DEAD
	var cfg = data.kamikaze_config
	var impact_coords = from_coords + (move_dir * cfg.forward_cell_offset)
	var target_pos = api.get_cell_world_pos.call(impact_coords)
	
	# Якщо уламки летять за межі столу
	if target_pos == Vector3.INF:
		queue_free()
		return
		
	# Падіння з повітря по інерції на наступну клітинку
	if cfg.fall_duration > 0.0:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(self, "global_position", target_pos, cfg.fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "rotation:z", rotation.z + PI * 1.5, cfg.fall_duration)
		await tween.finished
		
	# Вибух по площі (friendly fire по всіх на клітинці!)
	api.detonate_at.call(impact_coords, cfg.explosion_radius, cfg.damage, cfg.hit_air_targets)
	queue_free()
