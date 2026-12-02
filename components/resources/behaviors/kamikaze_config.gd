extends EnemyBehaviorConfig
class_name KamikazeConfig

@export var damage: float = 150.0
@export var explosion_radius: int = 0       # 0 = тільки клітинка падіння, 1 = 3x3
@export var forward_cell_offset: int = 1    # На скільки клітинок вперед по інерції впаде при збитті (0 для наземних)
@export var fall_duration: float = 0.35     # Час падіння з повітря на землю
@export var hit_air_targets: bool = false
