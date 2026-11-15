extends PlantBehaviorConfig
class_name RangedAttackConfig

@export var rate: float = 1.5
## Частка кліпу Attack (0..1), на якій відбувається постріл
@export_range(0.0, 1.0, 0.01) var fire_time_ratio: float = 0.5
@export var range: int = 5
@export var projectile_data: ProjectileData
