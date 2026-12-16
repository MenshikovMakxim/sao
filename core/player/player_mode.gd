extends Node3D

const VR_PLAYER_SCENE: PackedScene = preload("res://core/player/player.tscn")

@export var desktop_player_path: NodePath = ^"DebugPlayer"

var _vr_player: XROrigin3D

## Обирає VR-гравця, якщо шолом активний, інакше залишає комп'ютерне керування.
func _ready() -> void:
	if _is_headset_active():
		_enable_vr()
	else:
		_enable_desktop()

## Перевіряє, чи OpenXR ініціалізовано з під'єднаним шоломом.
func _is_headset_active() -> bool:
	var xr := XRServer.find_interface("OpenXR")
	return xr != null and xr.is_initialized()

## Ховає комп'ютерного гравця та додає VR-гравця з тим самим стартовим положенням.
func _enable_vr() -> void:
	var desktop := get_node_or_null(desktop_player_path) as Node3D
	if desktop:
		var desktop_camera := desktop.get_node_or_null("Camera3D") as Camera3D
		if desktop_camera:
			desktop_camera.current = false
		desktop.visible = false
		desktop.process_mode = Node.PROCESS_MODE_DISABLED

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_vr_player = VR_PLAYER_SCENE.instantiate() as XROrigin3D
	add_child(_vr_player)
	if desktop:
		_vr_player.global_transform = desktop.global_transform

	var vr_camera := _vr_player.get_node_or_null("XRCamera3D") as XRCamera3D
	if vr_camera:
		vr_camera.current = true

	print("Гравець: VR (OpenXR), лівий стік — рух")

## Вмикає комп'ютерного гравця, якщо шолом не під'єднано.
func _enable_desktop() -> void:
	var desktop := get_node_or_null(desktop_player_path) as Node3D
	if desktop:
		desktop.process_mode = Node.PROCESS_MODE_INHERIT
		desktop.visible = true
		var desktop_camera := desktop.get_node_or_null("Camera3D") as Camera3D
		if desktop_camera:
			desktop_camera.current = true

	print("Гравець: комп'ютер (WASD + миша)")
