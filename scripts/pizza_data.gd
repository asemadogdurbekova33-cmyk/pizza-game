class_name PizzaData
extends RefCounted

## Данные пиццы: тесто, соус, сыр, начинки, выпекание и нарезка.
## Используется для хранения состояния приготовляемой пиццы и её проверки.

# Наличие и тип теста
var has_dough: bool = false
var dough_type: StringName = &"white" # &"white" (обычное) или &"wheat" (пшеничное)

# Наличие и точки нанесения соуса
var has_sauce: bool = false
var sauce_points: PackedVector2Array = PackedVector2Array()

# Наличие и точки нанесения сыра
var has_cheese: bool = false
var cheese_points: PackedVector2Array = PackedVector2Array()

# Список начинок: каждый элемент — словарь {"type": StringName, "position": Vector2}
var toppings: Array[Dictionary] = []

# Степень прожарки: 0.0 = сырая, 0.5 = идеальная, 0.75 = хорошо прожаренная, 1.0 = сгоревшая
var bake_level: float = 0.0
var bake_stage: int = 0 # 0 = сырая, 1 = нормально испеченная (normal), 2 = хорошо прожаренная (well_done), 3 = сгорела
var is_baked: bool = false

# Линии нарезки: массив отрезков [start_pos, end_pos]
var cut_lines: Array[PackedVector2Array] = []
var slice_count: int = 0

# Упакована ли пицца в коробку и закрыта ли коробка
var in_box: bool = false
var box_closed: bool = false


## Сбросить все параметры пиццы к начальным значениям (чистый стол)
func reset() -> void:
	has_dough = false
	dough_type = &"white"
	has_sauce = false
	sauce_points.clear()
	has_cheese = false
	cheese_points.clear()
	toppings.clear()
	bake_level = 0.0
	bake_stage = 0
	is_baked = false
	cut_lines.clear()
	slice_count = 0
	in_box = false
	box_closed = false


## Установить тесто на пиццу
func set_dough(type: StringName) -> void:
	has_dough = true
	dough_type = type


## Добавить один кусочек начинки на пиццу в локальных координатах
func add_topping(type: StringName, pos: Vector2) -> void:
	toppings.append({
		"type": type,
		"position": pos,
		"spawn_time": Time.get_ticks_msec() / 1000.0
	})


## Добавить точку траектории нанесения соуса
func add_sauce_point(pos: Vector2) -> void:
	sauce_points.append(pos)
	if sauce_points.size() >= 18:
		has_sauce = true


## Добавить точку траектории нанесения сыра
func add_cheese_point(pos: Vector2) -> void:
	cheese_points.append(pos)
	if cheese_points.size() >= 18:
		has_cheese = true


## Добавить линию разреза через пиццу и пересчитать количество кусочков
## Линия обрезается строго по радиусу пиццы (115.0 px), чтобы рез не выходил за ее пределы на стол/доску
func add_cut(start_pos: Vector2, end_pos: Vector2) -> void:
	var clipped: PackedVector2Array = _clip_line_to_circle(start_pos, end_pos, 115.0)
	if clipped.size() == 2:
		cut_lines.append(clipped)
		var cuts: int = cut_lines.size()
		slice_count = cuts * 2


## Вспомогательная функция для обрезки отрезка окружностью пиццы
static func _clip_line_to_circle(p1: Vector2, p2: Vector2, r: float) -> PackedVector2Array:
	var d: Vector2 = p2 - p1
	var dr2: float = d.length_squared()
	if dr2 < 0.0001:
		if p1.length() <= r:
			return PackedVector2Array([p1, p2])
		return PackedVector2Array()

	# Пересечение прямой p1 + t*d с окружностью radius r centered at (0,0)
	# ||p1 + t*d||^2 = r^2  => t^2*|d|^2 + 2*t*(p1 . d) + (|p1|^2 - r^2) = 0
	var a: float = dr2
	var b: float = 2.0 * p1.dot(d)
	var c: float = p1.length_squared() - r * r
	var discr: float = b * b - 4.0 * a * c

	if discr < 0.0:
		return PackedVector2Array()

	var sqrt_discr: float = sqrt(discr)
	var t_enter: float = (-b - sqrt_discr) / (2.0 * a)
	var t_exit: float = (-b + sqrt_discr) / (2.0 * a)

	# Ограничиваем t диапазоном от 0.0 до 1.0 (фактическим отрезком свайпа)
	var t0: float = maxf(0.0, minf(1.0, t_enter))
	var t1: float = maxf(0.0, minf(1.0, t_exit))

	if t0 >= t1:
		return PackedVector2Array()

	return PackedVector2Array([p1 + d * t0, p1 + d * t1])


## Получить количество кусочков конкретного типа начинки
func get_topping_count(type: StringName) -> int:
	var count: int = 0
	for item: Dictionary in toppings:
		if item.get("type", &"") == type:
			count += 1
	return count


## Получить общее количество всех начинок на пицце
func get_total_toppings() -> int:
	return toppings.size()


## Сводка по всем начинкам: тип -> количество
func get_toppings_summary() -> Dictionary:
	var summary: Dictionary = {}
	for item: Dictionary in toppings:
		var t: StringName = item.get("type", &"")
		summary[t] = summary.get(t, 0) + 1
	return summary
