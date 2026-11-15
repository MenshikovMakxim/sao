extends Resource
class_name PlantBehaviorConfig

## Скрипт поведінки (має успадковувати PlantBehavior)
@export var behavior_script: Script

## Створює новий екземпляр поведінки за вказаним скриптом.
func create_behavior() -> PlantBehavior:
	if behavior_script == null:
		return null
	return behavior_script.new() as PlantBehavior
