extends Resource
class_name EnemyData

@export var id: String
@export var display_name: String
@export var visual_model: PackedScene

@export_category("Ешелон та Рух")
@export var combat_layer: Types.CombatLayer = Types.CombatLayer.GROUND
@export var height_offset: float = 0.0 # 0.0 для ходячих, ~0.8 - 1.2 для летючих
@export var move_speed: float = 0.35

@export_category("Характеристики")
@export var max_health: float = 100.0

@export_category("Поведінка")
## Модулі поведінки: MeleeAttackConfig, KamikazeConfig тощо
@export var behaviors: Array[EnemyBehaviorConfig] = []
