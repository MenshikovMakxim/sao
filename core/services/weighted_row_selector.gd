extends RefCounted
class_name WeightedRowSelector

var _base_weights: Array[float] = []
var _current_weights: Array[float] = []

## Ініціалізує ваги для кожного рядка; неперелічені рядки отримують вагу 1.0.
func _init(row_count: int, custom_weights: Array[float] = []) -> void:
	_base_weights.resize(row_count)
	_current_weights.resize(row_count)
	
	for i in range(row_count):
		var w = custom_weights[i] if i < custom_weights.size() else 1.0
		_base_weights[i] = w
		_current_weights[i] = w * 0.5 # Невеликий стартовий розгін

## Повертає індекс рядка (0 .. row_count - 1) з урахуванням накопичених ваг
func pick_row() -> int:
	var total_weight: float = 0.0
	
	# 1. Накопичуємо вагу для всіх активних рядків
	for i in range(_base_weights.size()):
		if _base_weights[i] > 0.0:
			_current_weights[i] += _base_weights[i]
			total_weight += _current_weights[i]
			
	if total_weight <= 0.0:
		return 0
		
	# 2. Крутимо рулетку (Weighted Random)
	var roll = randf() * total_weight
	var cumulative: float = 0.0
	var chosen_row: int = 0
	
	for i in range(_current_weights.size()):
		if _base_weights[i] <= 0.0:
			continue
		cumulative += _current_weights[i]
		if roll <= cumulative:
			chosen_row = i
			break
			
	# 3. Штрафуємо вибраний рядок (як у PvZ — скидаємо накопичену перевагу)
	_current_weights[chosen_row] = 0.0
	
	return chosen_row
