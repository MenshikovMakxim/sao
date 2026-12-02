extends Resource
class_name EnemyBehaviorConfig

## Скрипт поведінки (має успадковувати EnemyBehavior)
@export var behavior_script: Script

## Створює новий екземпляр поведінки за вказаним скриптом.
func create_behavior() -> EnemyBehavior:
	if behavior_script == null:
		return null
	return behavior_script.new() as EnemyBehavior
