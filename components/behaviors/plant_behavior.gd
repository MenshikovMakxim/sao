extends Node
class_name PlantBehavior

var plant: PlantBase
var world: PlantWorldAPI
var config: PlantBehaviorConfig

## Ініціалізує поведінку посиланнями на рослину, світ та її конфігурацією.
func setup(p_plant: PlantBase, p_world: PlantWorldAPI, p_config: PlantBehaviorConfig = null) -> void:
	plant = p_plant
	world = p_world
	config = p_config
	_on_setup()

## Викликається після того, як поведінка отримала посилання та конфіг.
func _on_setup() -> void:
	pass

## Чи бачить поведінка ціль (для рослин, які реагують на ворогів).
func has_target() -> bool:
	return false

## Увімкнути/вимкнути активну фазу (атака, генерація тощо).
func set_active(_active: bool) -> void:
	pass
