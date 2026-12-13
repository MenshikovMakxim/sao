extends Node3D 
class_name DebugPlayer

const GROUND_ENEMY_ID := "test_ground_enemy"
const FLYING_ENEMY_ID := "test_flying_enemy"

var sensitivity: float = 0.002
var speed: float = 2.0

@onready var camera = $Camera3D
@onready var right_fake_controller = $FakeRightHand
@onready var raycast: RayCast3D = $FakeRightHand/RayCast3D
@onready var planter: PlanterComponent = $FakeRightHand/Planter
@onready var enemy_deployer: EnemyDeployerComponent = $FakeRightHand/EnemyDeployer

## Захоплює курсор миші для режиму вільного огляду.
func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

## Обробляє огляд мишею, садіння, спавн ворогів і вихід із захоплення курсора.
func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			enemy_deployer.enemy_id = GROUND_ENEMY_ID
			print("Вибрано ворога: ", GROUND_ENEMY_ID)
		elif event.keycode == KEY_2:
			enemy_deployer.enemy_id = FLYING_ENEMY_ID
			print("Вибрано ворога: ", FLYING_ENEMY_ID)

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensitivity)
		camera.rotate_x(-event.relative.y * sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -1.5, 1.5)
		
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			if _press_display_screen():
				return
			# Просто смикаємо компонент за ниточку
			planter.try_plant("test_plant")

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			enemy_deployer.try_spawn()

## Рухає гравця клавішами WASD і синхронізує фейкову руку з камерою.
func _process(delta):
	var dir = Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir.z -= 1
	if Input.is_key_pressed(KEY_S): dir.z += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	
	dir = (transform.basis * dir).normalized()
	position += dir * speed * delta

	right_fake_controller.global_position = camera.global_position + camera.global_transform.basis * Vector3(0.2, -0.2, -0.5)
	right_fake_controller.global_rotation = camera.global_rotation

	var screen := _get_display_screen()
	if screen:
		screen.hover_at(raycast.get_collision_point())

## Повертає екран дисплея під променем або null.
func _get_display_screen() -> DisplayScreen:
	raycast.force_raycast_update()
	if not raycast.is_colliding():
		return null

	var node := raycast.get_collider() as Node
	while node:
		if node is DisplayScreen:
			return node as DisplayScreen
		node = node.get_parent()

	return null

## Передає клік у меню дисплея, якщо промінь націлений на екран.
func _press_display_screen() -> bool:
	var screen := _get_display_screen()
	if screen == null:
		return false

	screen.press_at(raycast.get_collision_point())
	return true
