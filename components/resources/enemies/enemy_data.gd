extends Resource
class_name EnemyData

@export var id: String
@export var display_name: String
@export var visual_model: PackedScene

@export_category("Ешелон та Рух")
@export var combat_layer: Types.CombatLayer = Types.CombatLayer.GROUND
@export var height_offset: float = 0.0 # 0.0 для ходячих, ~0.8 - 1.2 для летючих
@export var move_speed: float = 0.35

@export_category("Бойові характеристики")
@export var max_health: float = 100.0
@export var damage: float = 20.0
@export var attack_rate: float = 1.0

@export_category("Спеціальна смерть (Камікадзе)")
@export var kamikaze_config: KamikazeConfig # Якщо заповнено — ворог вибухає/падає при смерті або контакті
