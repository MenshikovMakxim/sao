extends Resource
class_name PlantData

@export var id: String
@export var display_name: String
@export var max_health: float = 100.0
@export var planting_cooldown: float = 1.5
@export var visual_model: PackedScene

## Модулі поведінки: RangedAttackConfig, ResourceGenConfig тощо
@export var behaviors: Array[PlantBehaviorConfig] = []
