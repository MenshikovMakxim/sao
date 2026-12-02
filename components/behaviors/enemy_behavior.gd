extends Node
class_name EnemyBehavior

var enemy: EnemyBase
var world: EnemyWorldAPI
var config: EnemyBehaviorConfig

## Ініціалізує поведінку посиланнями на ворога, світ та її конфігурацією.
func setup(p_enemy: EnemyBase, p_world: EnemyWorldAPI, p_config: EnemyBehaviorConfig = null) -> void:
	enemy = p_enemy
	world = p_world
	config = p_config
	_on_setup()

## Викликається після того, як поведінка отримала посилання та конфіг.
func _on_setup() -> void:
	pass

## Повертає true, якщо поведінка бере обробку смерті на себе.
func on_death() -> bool:
	return false

## Увімкнути/вимкнути активну фазу поведінки.
func set_active(_active: bool) -> void:
	pass
