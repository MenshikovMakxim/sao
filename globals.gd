extends Node

#Constants
const PLANT_BASE_SCENE = preload("res://components/entities/plant_base.tscn")
const PROJECTILE_BASE_SCENE = preload("res://components/entities/projectile_base.tscn")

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
