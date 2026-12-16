extends Node

#Constants
const PLANT_BASE_SCENE = preload("res://components/entities/plant_base.tscn")
const PROJECTILE_BASE_SCENE = preload("res://components/entities/projectile_base.tscn")

## Поточний рівень, параметри якого діють на всю сцену.
var current_level: LevelData = null
## Рівень, який треба автоматично запустити після перезавантаження сцени.
var pending_level: LevelData = null

## Створює новий екземпляр базової рослини.
func get_base_plant() -> PlantBase:
	return PLANT_BASE_SCENE.instantiate() as PlantBase

## Створює новий екземпляр базового снаряда.
func get_base_projectile() -> ProjectileBase:
	return PROJECTILE_BASE_SCENE.instantiate() as ProjectileBase

# ==========================================
# РЕЄСТР РОСЛИН
# ==========================================
var plants_db: Dictionary = {
	# Ключ - це ID, значення - файл налаштувань (Resource)
	"test_plant": preload("res://components/resources/plants/test_plant.tres"),
}

## Повертає дані рослини за id або null, якщо її не знайдено.
func get_plant(id: String) -> PlantData:
	if plants_db.has(id):
		return plants_db[id]
	printerr("Помилка: Рослину '", id, "' не знайдено в базі!")
	return null

# ==========================================
# РЕЄСТР ВОРОГІВ
# ==========================================
var enemies_db: Dictionary = {
	"test_ground_enemy": preload("res://components/resources/enemies/test_ground_enemy.tres"),
	"test_flying_enemy": preload("res://components/resources/enemies/test_flying_enemy.tres"),
}

## Повертає дані ворога за id або null, якщо його не знайдено.
func get_enemy(id: String) -> EnemyData:
	if enemies_db.has(id):
		return enemies_db[id]
	printerr("Помилка: Ворога '", id, "' не знайдено в базі!")
	return null
