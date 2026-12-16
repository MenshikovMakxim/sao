extends XROrigin3D

@export var move_speed: float = 2.0
@export var move_deadzone: float = 0.2

var xr_interface: XRInterface

@onready var camera: XRCamera3D = $XRCamera3D
@onready var left_controller: XRController3D = $XRLeftController3D

## Ініціалізує OpenXR, вимикає V-Sync і вмикає рендер у шолом.
func _ready():
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		print("OpenXR ініціалізовано успішно!")
		
		# Вимикаємо V-Sync для VR (вимога продуктивності)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

		# Направляємо рендер у шолом
		get_viewport().use_xr = true
	else:
		print("Помилка OpenXR! Шолом не знайдено.")

## Рухає VR-риг лівим стіком відносно напрямку погляду, як WASD.
func _physics_process(delta: float) -> void:
	var input := left_controller.get_vector2("primary")
	var strength := _get_stick_strength(input)
	if strength <= 0.0:
		return

	var view_basis := camera.global_transform.basis
	var forward := -view_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = -global_transform.basis.z
		forward.y = 0.0
	forward = forward.normalized()

	var right := view_basis.x
	right.y = 0.0
	right = right.normalized()

	var direction := (right * input.x + forward * input.y).normalized()
	global_position += direction * move_speed * strength * delta

## Перетворює сирий вхід стіка на швидкість з урахуванням мертвої зони.
func _get_stick_strength(input: Vector2) -> float:
	var magnitude := minf(input.length(), 1.0)
	if magnitude <= move_deadzone:
		return 0.0

	var range_size := maxf(1.0 - move_deadzone, 0.01)
	return clampf((magnitude - move_deadzone) / range_size, 0.0, 1.0)
