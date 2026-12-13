extends XRController3D

@onready var planter: PlanterComponent = $Planter
@onready var raycast: RayCast3D = $RayCast3D

## Підключає обробник натискань кнопок VR-контролера.
func _ready():
	# Підключаємося до нативного сигналу натискання кнопок VR-контролера
	button_pressed.connect(_on_button_pressed)

## Садить рослину або натискає кнопку дисплея при натисканні тригера.
func _on_button_pressed(action_name: String):
	# В OpenXR тригер зазвичай називається "trigger_click" або як ти налаштував у Action Map
	if action_name == "trigger_click":
		if _press_display_screen():
			return
		planter.try_plant("test_plant")

## Повертає екран дисплея під променем контролера або null.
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
