extends Resource
class_name LevelData

@export var display_name: String = "Рівень"
@export var subtitle: String = ""
@export var total_waves: int = 10
@export var initial_delay: float = 10.0
@export var time_between_waves: float = 15.0
@export var enemy_count_scale: float = 1.0

@export_category("Оточення")
## Чи використовувати нічне освітлення та зоряне небо.
@export var is_night: bool = false

@export_category("Особливі вороги")
## Ймовірність, що конкретний ворог спавниться швидшим за звичайного.
@export_range(0.0, 1.0, 0.01) var fast_enemy_chance: float = 0.0
## Множник швидкості для швидких ворогів.
@export_range(1.0, 5.0, 0.05) var fast_enemy_speed_multiplier: float = 1.6
## Ймовірність, що конкретний ворог отримає зміну смуги.
@export_range(0.0, 1.0, 0.01) var lane_change_chance: float = 0.0
## Максимальна кількість змін смуги для одного ворога.
@export_range(0, 3, 1) var lane_change_max_per_enemy: int = 1

@export_category("Пульт")
## Перевизначення перезарядки пульта; 0 використовує значення з PlantData.
@export var planting_cooldown_override: float = 0.0

@export_category("Прогресія")
## Рівень, який запускається після перемоги; null означає фінальний рівень.
@export var next_level: LevelData = null
