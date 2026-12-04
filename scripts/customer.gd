class_name Customer
extends Node2D

## Customer (Посетитель) — визуальный персонаж клиента пиццерии.
## Отвечает за отрисовку мультяшного персонажа, анимацию эмоций,
## шкалу терпения и реакцию на полученную пиццу.

# Сигнал, когда терпение посетителя полностью иссякло
signal patience_depleted

# Параметры терпения
var patience: float = 100.0
var patience_rate: float = 1.6  # Скорость убывания терпения (чуть быстрее и живее)
var patience_depleted_fired: bool = false

# Идентификатор персонажа: &"regular", &"alicante", &"homeless", &"schoolboy", &"grandma", &"skater", &"business"
var character_id: StringName = &"regular"

# Флаг: отрисовывается ли клиент родительским узлом (Hall)
# Если true, клиент не рисует себя в собственном _draw(),
# чтобы Hall мог нарисовать его строго за барной стойкой.
var is_drawn_by_parent: bool = false

# Визуальные параметры внешности (рандомизируются для каждого нового посетителя)
var skin_color: Color = Color(0.96, 0.80, 0.68)
var hair_color: Color = Color(0.30, 0.18, 0.12)
var hair_style: int = 0         # 0..5
var shirt_color: Color = Color(0.28, 0.52, 0.78)
var shirt_style: int = 0        # 0: классика, 1: воротник/поло, 2: v-вырез, 3: полосатая
var shirt_accent_color: Color = Color(0.95, 0.95, 0.95)
var accessory: int = 0          # 0: нет, 1: круглые очки, 2: квадратные очки, 3: усы, 4: галстук-бабочка, 5: кепка
var eye_type: int = 0           # 0: стандартные, 1: большие сияющие
var cheeks_blush: bool = true

# Параметры анимации реакции на доставку
var is_reacting_delivery: bool = false
var delivery_success: bool = true
var delivery_satisfaction: float = 1.0
var delivery_reaction_time: float = 0.0
var bounce_offset_y: float = 0.0
var shake_offset_x: float = 0.0

# Палитры для процедурной генерации внешности
const SKIN_PALETTE: Array[Color] = [
	Color(0.98, 0.86, 0.75),  # Светлая
	Color(0.95, 0.78, 0.65),  # Теплая
	Color(0.86, 0.67, 0.52),  # Смуглая
	Color(0.68, 0.48, 0.35),  # Загорелая
	Color(0.48, 0.32, 0.22)   # Темная
]

const HAIR_PALETTE: Array[Color] = [
	Color(0.12, 0.10, 0.10),  # Черные
	Color(0.34, 0.20, 0.12),  # Шатен / темно-каштановые
	Color(0.55, 0.32, 0.18),  # Светло-каштановые
	Color(0.88, 0.76, 0.42),  # Блонд
	Color(0.72, 0.28, 0.15),  # Рыжие
	Color(0.65, 0.65, 0.68)   # Седые
]

const SHIRT_PALETTE: Array[Color] = [
	Color(0.86, 0.28, 0.28),  # Красный
	Color(0.25, 0.52, 0.82),  # Синий
	Color(0.28, 0.68, 0.45),  # Зеленый
	Color(0.92, 0.72, 0.20),  # Желтый
	Color(0.60, 0.36, 0.72),  # Фиолетовый
	Color(0.92, 0.52, 0.22),  # Оранжевый
	Color(0.22, 0.65, 0.68),  # Бирюзовый
	Color(0.30, 0.30, 0.34)   # Графитовый
]


func _ready() -> void:
	# Если позиция не была установлена вручную, центрируем клиента за стойкой (x=360, y=480)
	if position == Vector2.ZERO:
		position = Vector2(360, 480)

	# Генерируем случайную внешность
	randomize_appearance()

	# Подключаемся к сигналу терпения из GameManager, если он доступен
	var gm = _get_game_manager()
	if gm and gm.has_signal("patience_changed") and not gm.patience_changed.is_connected(_on_gm_patience_changed):
		gm.patience_changed.connect(_on_gm_patience_changed)
	if gm and gm.has_signal("pest_resolved") and not gm.pest_resolved.is_connected(_on_pest_resolved):
		gm.pest_resolved.connect(_on_pest_resolved)


func _on_pest_resolved(caught: bool) -> void:
	if not caught:
		# Клиент в ужасе качает головой при виде мыши
		play_delivery_reaction(0.1)


func _get_game_manager() -> Node:
	if has_node("/root/GameManager"):
		return get_node("/root/GameManager")
	return null


## Обработчик изменения терпения из синглтона игры
func _on_gm_patience_changed(new_patience: float) -> void:
	patience = new_patience
	_check_patience()
	_request_redraw()


func _process(delta: float) -> void:
	# 1. Обновление терпения только в фазе приёма заказа CUSTOMER_ORDER
	var gm = _get_game_manager()
	var is_ordering: bool = false
	if typeof(GameManager) != TYPE_NIL and "state" in GameManager:
		is_ordering = (GameManager.state == GameManager.State.CUSTOMER_ORDER)
	if gm and "state" in gm:
		is_ordering = (gm.state == gm.State.CUSTOMER_ORDER)

	if is_ordering and patience > 0.0:
		patience = maxf(0.0, patience - patience_rate * delta)
		if typeof(GameManager) != TYPE_NIL and "customer_patience" in GameManager:
			GameManager.customer_patience = patience
		if gm and "customer_patience" in gm:
			gm.customer_patience = patience
		_check_patience()
		_request_redraw()

	# 2. Анимация реакции на доставку пиццы (прыжок от радости или тряска от досады)
	if is_reacting_delivery:
		delivery_reaction_time += delta
		if delivery_success:
			# Прыжки счастья с затуханием
			var bounce_damping: float = maxf(0.0, 1.0 - delivery_reaction_time / 2.5)
			bounce_offset_y = -absf(sin(delivery_reaction_time * 10.0)) * 18.0 * bounce_damping
			shake_offset_x = 0.0
		else:
			# Дрожь и отрицательное покачивание головой
			var shake_damping: float = maxf(0.0, 1.0 - delivery_reaction_time / 2.5)
			shake_offset_x = sin(delivery_reaction_time * 24.0) * 8.0 * shake_damping
			bounce_offset_y = 0.0

		if delivery_reaction_time > 2.5:
			is_reacting_delivery = false
			bounce_offset_y = 0.0
			shake_offset_x = 0.0

		_request_redraw()


## Проверка исчерпания терпения
func _check_patience() -> void:
	if patience <= 0.0 and not patience_depleted_fired:
		patience_depleted_fired = true
		patience_depleted.emit()


## Уменьшить терпение на фиксированную величину (например, при вопросе "Что?")
func reduce_patience(amount: float) -> void:
	patience = maxf(0.0, patience - amount)
	if typeof(GameManager) != TYPE_NIL and "customer_patience" in GameManager:
		GameManager.customer_patience = patience
	var gm = _get_game_manager()
	if gm and "customer_patience" in gm:
		gm.customer_patience = patience
	_check_patience()
	_request_redraw()


## Запрос перерисовки себя и родителя (если нас рисует Hall)
func _request_redraw() -> void:
	queue_redraw()
	if is_drawn_by_parent and get_parent() != null:
		get_parent().queue_redraw()


## Установить конкретного персонажа или случайного посетителя
func set_character(c_id: StringName) -> void:
	character_id = c_id
	patience = 100.0
	patience_depleted_fired = false
	is_reacting_delivery = false
	delivery_reaction_time = 0.0
	bounce_offset_y = 0.0
	shake_offset_x = 0.0

	match c_id:
		&"alicante": # Шеф-повар Аликанте (соперник)
			skin_color = Color(0.96, 0.78, 0.65)
			hair_color = Color(0.12, 0.10, 0.10)
			shirt_color = Color(0.95, 0.95, 0.98) # Белый поварской китель
			shirt_accent_color = Color(0.85, 0.15, 0.15) # Красный платок
			shirt_style = 1
			hair_style = 0
			accessory = 3 # Большие усы
			eye_type = 0
			cheeks_blush = false

		&"homeless": # Бродяга (добрый бедняк)
			skin_color = Color(0.88, 0.74, 0.60)
			hair_color = Color(0.72, 0.72, 0.75) # Седые волосы
			shirt_color = Color(0.38, 0.32, 0.25) # Старая куртка
			shirt_accent_color = Color(0.55, 0.45, 0.35)
			shirt_style = 0
			hair_style = 1
			accessory = 0
			eye_type = 0
			cheeks_blush = true

		&"schoolboy": # Школьник в кепке
			skin_color = Color(0.98, 0.86, 0.75)
			hair_color = Color(0.55, 0.32, 0.18)
			shirt_color = Color(0.95, 0.75, 0.15) # Желтая толстовка
			shirt_accent_color = Color(0.2, 0.2, 0.2)
			shirt_style = 3
			hair_style = 3
			accessory = 5 # Кепка
			eye_type = 1 # Большие сияющие глаза
			cheeks_blush = true

		&"grandma": # Бабушка
			skin_color = Color(0.95, 0.82, 0.72)
			hair_color = Color(0.82, 0.82, 0.85) # Седые волосы
			shirt_color = Color(0.82, 0.52, 0.65) # Розовый вязаный свитер
			shirt_accent_color = Color(0.95, 0.88, 0.90)
			shirt_style = 2
			hair_style = 4
			accessory = 1 # Очки
			eye_type = 0
			cheeks_blush = true

		&"skater": # Скейтер
			skin_color = Color(0.95, 0.80, 0.66)
			hair_color = Color(0.25, 0.18, 0.12)
			shirt_color = Color(0.25, 0.65, 0.42) # Зеленое худи
			shirt_accent_color = Color(0.15, 0.15, 0.15)
			shirt_style = 0
			hair_style = 5
			accessory = 5 # Кепка
			eye_type = 0
			cheeks_blush = false

		&"business": # Деловой клиент
			skin_color = Color(0.96, 0.82, 0.70)
			hair_color = Color(0.15, 0.12, 0.10)
			shirt_color = Color(0.20, 0.28, 0.45) # Синий пиджак
			shirt_accent_color = Color(0.85, 0.2, 0.2) # Красный галстук
			shirt_style = 1
			hair_style = 2
			accessory = 2 # Прямоугольные очки
			eye_type = 0
			cheeks_blush = false

		_:
			character_id = &"regular"
			randomize_appearance()
			return

	_request_redraw()


## Случайная генерация нового посетителя
func randomize_appearance() -> void:
	skin_color = SKIN_PALETTE[randi() % SKIN_PALETTE.size()]
	hair_color = HAIR_PALETTE[randi() % HAIR_PALETTE.size()]
	shirt_color = SHIRT_PALETTE[randi() % SHIRT_PALETTE.size()]
	shirt_style = randi() % 4
	shirt_accent_color = Color(0.95, 0.95, 0.95) if randf() > 0.5 else Color(0.15, 0.15, 0.18)
	hair_style = randi() % 6
	accessory = randi() % 6
	eye_type = randi() % 2
	cheeks_blush = randf() > 0.3

	patience = 100.0
	patience_depleted_fired = false
	is_reacting_delivery = false
	delivery_reaction_time = 0.0
	bounce_offset_y = 0.0
	shake_offset_x = 0.0

	_request_redraw()


## Получить текущее настроение посетителя строкой
func get_mood() -> String:
	if is_reacting_delivery:
		return "ecstatic" if delivery_success else "disappointed"
	if patience >= 70.0:
		return "happy"
	elif patience >= 40.0:
		return "neutral"
	elif patience >= 15.0:
		return "annoyed"
	else:
		return "angry"


## Воспроизвести анимацию реакции на доставку пиццы
func play_delivery_reaction(satisfaction: float) -> void:
	is_reacting_delivery = true
	delivery_satisfaction = satisfaction
	delivery_success = (satisfaction >= 0.5)
	delivery_reaction_time = 0.0
	bounce_offset_y = 0.0
	shake_offset_x = 0.0
	_request_redraw()


## Алиас для реакции на выдачу заказа
func trigger_delivery_reaction(_is_happy: bool = true, satisfaction: float = 1.0) -> void:
	play_delivery_reaction(satisfaction)


## Стандартный метод отрисовки Godot (используется при standalone запуске)
func _draw() -> void:
	if not is_drawn_by_parent:
		draw_customer(self, Vector2.ZERO)


## Основной метод отрисовки посетителя.
## Может вызываться как самим узлом Customer, так и родительским узлом Hall
## для точного контроля слоев (counter поверх туловища).
func draw_customer(ci: CanvasItem, origin: Vector2 = Vector2.ZERO) -> void:
	var mood: String = get_mood()
	var center: Vector2 = origin + Vector2(shake_offset_x, bounce_offset_y)

	# 1. Задняя часть волос (для длинных причесок и каре)
	_draw_hair_back(ci, center)

	# 2. Туловище и одежда (от шеи до линии стойки)
	_draw_body(ci, center)

	# 3. Шея и голова
	_draw_head_and_neck(ci, center, mood)

	# 4. Лицо (глаза, брови, нос, рот, румянец)
	_draw_face(ci, center, mood)

	# 5. Передняя часть волос (челка, прическа)
	_draw_hair_front(ci, center)

	# 6. Аксессуары (очки, усы, бабочка, кепка)
	_draw_accessories(ci, center)

	# 7. Эффекты реакции (сердечки при радости, пар/капли при недовольстве)
	if is_reacting_delivery:
		_draw_reaction_effects(ci, center)

	# 8. Шкала терпения над головой посетителя
	_draw_patience_bar(ci, center)


# --- Внутренние методы отрисовки элементов персонажа ---

## Задние локоны волос
func _draw_hair_back(ci: CanvasItem, center: Vector2) -> void:
	var head_y: float = center.y - 110.0
	var head_x: float = center.x

	match hair_style:
		1: # Пышные кудри / афро (облако за головой)
			var puff_offsets: Array[Vector2] = [
				Vector2(-42, -25), Vector2(-48, 0), Vector2(-42, 25),
				Vector2(42, -25), Vector2(48, 0), Vector2(42, 25),
				Vector2(-25, -45), Vector2(0, -50), Vector2(25, -45)
			]
			for offset: Vector2 in puff_offsets:
				ci.draw_circle(Vector2(head_x + offset.x, head_y + offset.y), 24.0, hair_color)
		2: # Каре / длинные волосы по бокам
			var left_poly: PackedVector2Array = [
				Vector2(head_x - 44, head_y - 20),
				Vector2(head_x - 56, head_y + 40),
				Vector2(head_x - 30, head_y + 45),
				Vector2(head_x - 25, head_y)
			]
			var right_poly: PackedVector2Array = [
				Vector2(head_x + 44, head_y - 20),
				Vector2(head_x + 56, head_y + 40),
				Vector2(head_x + 30, head_y + 45),
				Vector2(head_x + 25, head_y)
			]
			ci.draw_colored_polygon(left_poly, hair_color)
			ci.draw_colored_polygon(right_poly, hair_color)


## Отрисовка тела и рубашки
func _draw_body(ci: CanvasItem, center: Vector2) -> void:
	var body_top_y: float = center.y - 50.0
	var body_bottom_y: float = center.y + 45.0
	var shoulder_width: float = 72.0

	# Трапеция плеч и туловища
	var body_poly: PackedVector2Array = [
		Vector2(center.x - 24, body_top_y),
		Vector2(center.x - shoulder_width, body_top_y + 25.0),
		Vector2(center.x - shoulder_width + 10.0, body_bottom_y),
		Vector2(center.x + shoulder_width - 10.0, body_bottom_y),
		Vector2(center.x + shoulder_width, body_top_y + 25.0),
		Vector2(center.x + 24, body_top_y)
	]
	ci.draw_colored_polygon(body_poly, shirt_color)

	# Полоски на одежде, если выбран полосатый стиль
	if shirt_style == 3:
		for stripe_y: float in [body_top_y + 20.0, body_top_y + 40.0, body_top_y + 60.0, body_top_y + 80.0]:
			if stripe_y < body_bottom_y:
				ci.draw_line(
					Vector2(center.x - 55, stripe_y),
					Vector2(center.x + 55, stripe_y),
					shirt_accent_color,
					6.0
				)

	# Воротник рубашки
	match shirt_style:
		1: # Поло с воротником
			var collar_left: PackedVector2Array = [
				Vector2(center.x - 24, body_top_y - 2),
				Vector2(center.x - 30, body_top_y + 18),
				Vector2(center.x - 4, body_top_y + 12)
			]
			var collar_right: PackedVector2Array = [
				Vector2(center.x + 24, body_top_y - 2),
				Vector2(center.x + 30, body_top_y + 18),
				Vector2(center.x + 4, body_top_y + 12)
			]
			ci.draw_colored_polygon(collar_left, shirt_accent_color)
			ci.draw_colored_polygon(collar_right, shirt_accent_color)
		2: # V-образный вырез (видна шея)
			var v_poly: PackedVector2Array = [
				Vector2(center.x - 16, body_top_y),
				Vector2(center.x, body_top_y + 22),
				Vector2(center.x + 16, body_top_y)
			]
			ci.draw_colored_polygon(v_poly, skin_color)
			ci.draw_polyline(v_poly, Color(0, 0, 0, 0.2), 2.0)
		_: # Круглый вырез по умолчанию
			var collar_rect = Rect2(center.x - 18, body_top_y - 4, 36, 12)
			ci.draw_arc(collar_rect.get_center(), 16.0, 0.0, PI, 16, Color(0, 0, 0, 0.15), 3.0)


## Шея и основа головы
func _draw_head_and_neck(ci: CanvasItem, center: Vector2, mood: String) -> void:
	var head_y: float = center.y - 110.0
	var head_x: float = center.x

	# Шея
	var neck_rect = Rect2(head_x - 14, head_y + 35, 28, 28)
	ci.draw_rect(neck_rect, skin_color)
	# Легкая тень под подбородком
	ci.draw_line(
		Vector2(head_x - 14, head_y + 40),
		Vector2(head_x + 14, head_y + 40),
		Color(0, 0, 0, 0.12),
		3.0
	)

	# Уши
	ci.draw_circle(Vector2(head_x - 46, head_y + 4), 9.0, skin_color)
	ci.draw_circle(Vector2(head_x + 46, head_y + 4), 9.0, skin_color)
	ci.draw_arc(Vector2(head_x - 46, head_y + 4), 5.0, -PI * 0.5, PI * 0.5, 8, Color(0, 0, 0, 0.15), 1.5)
	ci.draw_arc(Vector2(head_x + 46, head_y + 4), 5.0, PI * 0.5, PI * 1.5, 8, Color(0, 0, 0, 0.15), 1.5)

	# Форма головы (округлая мультяшная форма)
	var current_skin = skin_color
	if mood == "angry":
		# Лицо краснеет от злости
		current_skin = skin_color.lerp(Color(0.95, 0.40, 0.40), 0.35)

	ci.draw_circle(Vector2(head_x, head_y), 45.0, current_skin)
	ci.draw_circle(Vector2(head_x, head_y + 12), 40.0, current_skin)


## Лицо: брови, глаза, щечки, нос, рот
func _draw_face(ci: CanvasItem, center: Vector2, mood: String) -> void:
	var head_y: float = center.y - 110.0
	var head_x: float = center.x

	var eye_y: float = head_y - 2.0
	var left_eye_x: float = head_x - 18.0
	var right_eye_x: float = head_x + 18.0

	# --- 1. Румянец на щечках ---
	if cheeks_blush or mood == "happy" or mood == "ecstatic":
		var blush_col: Color = Color(1.0, 0.45, 0.45, 0.35)
		ci.draw_circle(Vector2(head_x - 28, head_y + 14), 8.0, blush_col)
		ci.draw_circle(Vector2(head_x + 28, head_y + 14), 8.0, blush_col)

	# --- 2. Брови (угол наклона меняется в зависимости от терпения) ---
	var brow_y: float = eye_y - 16.0
	var brow_col: Color = hair_color.lerp(Color.BLACK, 0.4)

	match mood:
		"ecstatic", "happy":
			# Приподнятые дугообразные радостные брови
			ci.draw_arc(Vector2(left_eye_x, brow_y + 4), 10.0, -PI * 0.85, -PI * 0.15, 8, brow_col, 3.0)
			ci.draw_arc(Vector2(right_eye_x, brow_y + 4), 10.0, -PI * 0.85, -PI * 0.15, 8, brow_col, 3.0)
		"neutral":
			# Прямые спокойные брови
			ci.draw_line(Vector2(left_eye_x - 10, brow_y), Vector2(left_eye_x + 10, brow_y), brow_col, 2.5)
			ci.draw_line(Vector2(right_eye_x - 10, brow_y), Vector2(right_eye_x + 10, brow_y), brow_col, 2.5)
		"annoyed":
			# Слегка нахмуренные / обеспокоенные брови
			ci.draw_line(Vector2(left_eye_x - 10, brow_y + 3), Vector2(left_eye_x + 10, brow_y - 2), brow_col, 3.0)
			ci.draw_line(Vector2(right_eye_x - 10, brow_y - 2), Vector2(right_eye_x + 10, brow_y + 3), brow_col, 3.0)
		"angry", "disappointed":
			# Сердито сведенные к переносице брови (грозный вид)
			ci.draw_line(Vector2(left_eye_x - 10, brow_y - 4), Vector2(left_eye_x + 10, brow_y + 5), brow_col, 3.5)
			ci.draw_line(Vector2(right_eye_x - 10, brow_y + 5), Vector2(right_eye_x + 10, brow_y - 4), brow_col, 3.5)

	# --- 3. Глаза ---
	if mood == "ecstatic":
		# Зажмуренные от восторга глаза-дуги ^ ^
		ci.draw_arc(Vector2(left_eye_x, eye_y + 2), 9.0, -PI * 0.9, -PI * 0.1, 10, Color(0.15, 0.12, 0.12), 3.5)
		ci.draw_arc(Vector2(right_eye_x, eye_y + 2), 9.0, -PI * 0.9, -PI * 0.1, 10, Color(0.15, 0.12, 0.12), 3.5)
	else:
		# Обычные мультяшные круглые глазки с бликами
		ci.draw_circle(Vector2(left_eye_x, eye_y), 8.5, Color.WHITE)
		ci.draw_circle(Vector2(right_eye_x, eye_y), 8.5, Color.WHITE)

		# Зрачки
		var pupil_col = Color(0.12, 0.10, 0.10)
		var pupil_offset = Vector2.ZERO
		if mood == "annoyed":
			# Закатывает глаза вверх-вправо
			pupil_offset = Vector2(2.0, -2.0)
		elif mood == "angry":
			# Суженные агрессивные зрачки
			pupil_col = Color(0.25, 0.05, 0.05)

		var pupil_radius: float = 4.5 if mood != "angry" else 3.5
		ci.draw_circle(Vector2(left_eye_x + pupil_offset.x, eye_y + pupil_offset.y), pupil_radius, pupil_col)
		ci.draw_circle(Vector2(right_eye_x + pupil_offset.x, eye_y + pupil_offset.y), pupil_radius, pupil_col)

		# Белые искорки/блики
		ci.draw_circle(Vector2(left_eye_x + pupil_offset.x - 1.5, eye_y + pupil_offset.y - 1.5), 1.8, Color.WHITE)
		ci.draw_circle(Vector2(right_eye_x + pupil_offset.x - 1.5, eye_y + pupil_offset.y - 1.5), 1.8, Color.WHITE)

		# Если раздражен — полуприкрытые веки
		if mood == "annoyed":
			var eyelid_poly_l: PackedVector2Array = [
				Vector2(left_eye_x - 10, eye_y - 9),
				Vector2(left_eye_x + 10, eye_y - 9),
				Vector2(left_eye_x + 10, eye_y),
				Vector2(left_eye_x - 10, eye_y)
			]
			var eyelid_poly_r: PackedVector2Array = [
				Vector2(right_eye_x - 10, eye_y - 9),
				Vector2(right_eye_x + 10, eye_y - 9),
				Vector2(right_eye_x + 10, eye_y),
				Vector2(right_eye_x - 10, eye_y)
			]
			ci.draw_colored_polygon(eyelid_poly_l, skin_color)
			ci.draw_colored_polygon(eyelid_poly_r, skin_color)
			ci.draw_line(Vector2(left_eye_x - 9, eye_y), Vector2(left_eye_x + 9, eye_y), Color(0, 0, 0, 0.4), 1.5)
			ci.draw_line(Vector2(right_eye_x - 9, eye_y), Vector2(right_eye_x + 9, eye_y), Color(0, 0, 0, 0.4), 1.5)

	# --- 4. Аккуратный носик ---
	ci.draw_arc(Vector2(head_x, head_y + 8), 4.0, -PI * 0.3, PI * 0.8, 8, Color(0, 0, 0, 0.25), 2.0)

	# --- 5. Рот (меняется по настроению) ---
	var mouth_y: float = head_y + 24.0
	match mood:
		"ecstatic":
			# Широкая открытая улыбка с видимым языком
			var mouth_poly: PackedVector2Array = [
				Vector2(head_x - 16, mouth_y - 2),
				Vector2(head_x + 16, mouth_y - 2),
				Vector2(head_x + 12, mouth_y + 14),
				Vector2(head_x - 12, mouth_y + 14)
			]
			ci.draw_colored_polygon(mouth_poly, Color(0.45, 0.12, 0.15))
			# Белые зубки
			ci.draw_rect(Rect2(head_x - 12, mouth_y - 2, 24, 4), Color.WHITE)
			# Розовый язычок
			ci.draw_circle(Vector2(head_x, mouth_y + 10), 6.0, Color(0.92, 0.42, 0.52))
		"happy":
			# Довольная улыбка-дуга
			ci.draw_arc(Vector2(head_x, mouth_y - 4), 12.0, PI * 0.15, PI * 0.85, 12, Color(0.18, 0.12, 0.12), 3.0)
		"neutral":
			# Спокойная полуулыбка
			ci.draw_line(Vector2(head_x - 10, mouth_y + 2), Vector2(head_x + 10, mouth_y + 2), Color(0.18, 0.12, 0.12), 2.5)
		"annoyed":
			# Недовольная волнистая линия рта
			var mouth_pts: PackedVector2Array = [
				Vector2(head_x - 12, mouth_y + 4),
				Vector2(head_x - 4, mouth_y + 1),
				Vector2(head_x + 4, mouth_y + 5),
				Vector2(head_x + 12, mouth_y + 2)
			]
			ci.draw_polyline(mouth_pts, Color(0.18, 0.12, 0.12), 2.5)
		"angry", "disappointed":
			# Сердитый перевернутый рот-подкова
			ci.draw_arc(Vector2(head_x, mouth_y + 10), 12.0, -PI * 0.85, -PI * 0.15, 12, Color(0.25, 0.08, 0.08), 3.5)


## Передняя часть волос (челка, объем, пробор)
func _draw_hair_front(ci: CanvasItem, center: Vector2) -> void:
	var head_y: float = center.y - 110.0
	var head_x: float = center.x

	match hair_style:
		0: # Аккуратный пробор сбоку
			var hair_dome: PackedVector2Array = [
				Vector2(head_x - 46, head_y - 10),
				Vector2(head_x - 42, head_y - 42),
				Vector2(head_x - 10, head_y - 52),
				Vector2(head_x + 30, head_y - 50),
				Vector2(head_x + 46, head_y - 20),
				Vector2(head_x + 42, head_y - 5),
				Vector2(head_x + 20, head_y - 26),
				Vector2(head_x - 20, head_y - 24)
			]
			ci.draw_colored_polygon(hair_dome, hair_color)
			# Линия пробора
			ci.draw_line(Vector2(head_x - 15, head_y - 48), Vector2(head_x - 18, head_y - 28), hair_color.lerp(Color.BLACK, 0.3), 2.0)
		1: # Пышное афро спереди
			ci.draw_circle(Vector2(head_x - 24, head_y - 38), 24.0, hair_color)
			ci.draw_circle(Vector2(head_x, head_y - 44), 26.0, hair_color)
			ci.draw_circle(Vector2(head_x + 24, head_y - 38), 24.0, hair_color)
		2: # Высокий пучок / узелок на макушке
			ci.draw_circle(Vector2(head_x, head_y - 55), 18.0, hair_color)
			# Ободок или заколка
			ci.draw_line(Vector2(head_x - 12, head_y - 42), Vector2(head_x + 12, head_y - 42), shirt_color, 3.5)
			# Челка по бокам
			ci.draw_line(Vector2(head_x - 44, head_y - 12), Vector2(head_x - 32, head_y - 32), hair_color, 8.0)
			ci.draw_line(Vector2(head_x + 44, head_y - 12), Vector2(head_x + 32, head_y - 32), hair_color, 8.0)
		3: # Взъерошенные / колючие молодежные волосы
			var spikes: PackedVector2Array = [
				Vector2(head_x - 44, head_y - 15),
				Vector2(head_x - 38, head_y - 42),
				Vector2(head_x - 24, head_y - 32),
				Vector2(head_x - 15, head_y - 54),
				Vector2(head_x, head_y - 36),
				Vector2(head_x + 16, head_y - 56),
				Vector2(head_x + 26, head_y - 34),
				Vector2(head_x + 40, head_y - 44),
				Vector2(head_x + 46, head_y - 12),
				Vector2(head_x + 20, head_y - 24),
				Vector2(head_x - 20, head_y - 24)
			]
			ci.draw_colored_polygon(spikes, hair_color)
		4: # Залысина / солидный профессор (волосы по бокам ушей)
			ci.draw_circle(Vector2(head_x - 44, head_y - 4), 14.0, hair_color)
			ci.draw_circle(Vector2(head_x + 44, head_y - 4), 14.0, hair_color)
			ci.draw_arc(Vector2(head_x, head_y - 25), 44.0, -PI * 0.9, -PI * 0.1, 16, hair_color.lerp(Color.BLACK, 0.2), 3.0)
		5: # Челка-шторка / стильный боб
			var fringe_l: PackedVector2Array = [
				Vector2(head_x - 46, head_y - 20),
				Vector2(head_x - 38, head_y - 48),
				Vector2(head_x, head_y - 46),
				Vector2(head_x - 6, head_y - 18),
				Vector2(head_x - 28, head_y - 16)
			]
			var fringe_r: PackedVector2Array = [
				Vector2(head_x, head_y - 46),
				Vector2(head_x + 38, head_y - 48),
				Vector2(head_x + 46, head_y - 20),
				Vector2(head_x + 28, head_y - 16),
				Vector2(head_x + 6, head_y - 18)
			]
			ci.draw_colored_polygon(fringe_l, hair_color)
			ci.draw_colored_polygon(fringe_r, hair_color)


## Дополнительные аксессуары (очки, усы, бабочка, головной убор)
func _draw_accessories(ci: CanvasItem, center: Vector2) -> void:
	var head_y: float = center.y - 110.0
	var head_x: float = center.x
	var eye_y: float = head_y - 2.0

	match accessory:
		1: # Круглые хипстерские очки
			var frame_col = Color(0.20, 0.16, 0.14)
			ci.draw_arc(Vector2(head_x - 18, eye_y), 13.0, 0.0, TAU, 16, frame_col, 2.5)
			ci.draw_arc(Vector2(head_x + 18, eye_y), 13.0, 0.0, TAU, 16, frame_col, 2.5)
			# Переносица и дужки
			ci.draw_line(Vector2(head_x - 5, eye_y), Vector2(head_x + 5, eye_y), frame_col, 2.5)
			ci.draw_line(Vector2(head_x - 31, eye_y), Vector2(head_x - 44, eye_y + 2), frame_col, 2.0)
			ci.draw_line(Vector2(head_x + 31, eye_y), Vector2(head_x + 44, eye_y + 2), frame_col, 2.0)
		2: # Прямоугольные очки
			var frame_col = Color(0.15, 0.22, 0.35)
			var rect_l = Rect2(head_x - 30, eye_y - 10, 22, 18)
			var rect_r = Rect2(head_x + 8, eye_y - 10, 22, 18)
			ci.draw_rect(rect_l, frame_col, false, 2.5)
			ci.draw_rect(rect_r, frame_col, false, 2.5)
			ci.draw_line(Vector2(head_x - 8, eye_y), Vector2(head_x + 8, eye_y), frame_col, 2.5)
			ci.draw_line(Vector2(head_x - 30, eye_y), Vector2(head_x - 44, eye_y + 2), frame_col, 2.0)
			ci.draw_line(Vector2(head_x + 30, eye_y), Vector2(head_x + 44, eye_y + 2), frame_col, 2.0)
		3: # Пышные итальянские усы
			var stache_col = hair_color.lerp(Color.BLACK, 0.3)
			var stache_poly: PackedVector2Array = [
				Vector2(head_x - 22, head_y + 18),
				Vector2(head_x - 10, head_y + 14),
				Vector2(head_x, head_y + 16),
				Vector2(head_x + 10, head_y + 14),
				Vector2(head_x + 22, head_y + 18),
				Vector2(head_x + 14, head_y + 24),
				Vector2(head_x, head_y + 20),
				Vector2(head_x - 14, head_y + 24)
			]
			ci.draw_colored_polygon(stache_poly, stache_col)
		4: # Галстук-бабочка на воротнике
			var bow_col = Color(0.85, 0.20, 0.25)
			var bow_y: float = center.y - 46.0
			var bow_poly: PackedVector2Array = [
				Vector2(head_x - 16, bow_y - 8),
				Vector2(head_x, bow_y),
				Vector2(head_x - 16, bow_y + 8),
				Vector2(head_x + 16, bow_y + 8),
				Vector2(head_x, bow_y),
				Vector2(head_x + 16, bow_y - 8)
			]
			ci.draw_colored_polygon(bow_poly, bow_col)
			ci.draw_circle(Vector2(head_x, bow_y), 4.0, bow_col.lerp(Color.BLACK, 0.2))
		5: # Стильная кепка / берет
			var cap_col = Color(0.32, 0.35, 0.40)
			var cap_dome: PackedVector2Array = [
				Vector2(head_x - 48, head_y - 30),
				Vector2(head_x - 30, head_y - 58),
				Vector2(head_x + 30, head_y - 58),
				Vector2(head_x + 48, head_y - 30),
				Vector2(head_x + 20, head_y - 34),
				Vector2(head_x - 20, head_y - 34)
			]
			ci.draw_colored_polygon(cap_dome, cap_col)
			# Козырек
			var visor: PackedVector2Array = [
				Vector2(head_x - 44, head_y - 30),
				Vector2(head_x - 56, head_y - 20),
				Vector2(head_x - 10, head_y - 24)
			]
			ci.draw_colored_polygon(visor, cap_col.lerp(Color.BLACK, 0.2))

	# Специфические визуальные атрибуты сюжетных персонажей
	match character_id:
		&"alicante":
			# Белый поварской колпак шефа Аликанте (Chef Toque)
			var hat_base: Rect2 = Rect2(head_x - 38, head_y - 66, 76, 24)
			ci.draw_rect(hat_base, Color(0.95, 0.95, 0.98))
			ci.draw_rect(hat_base, Color(0.72, 0.72, 0.78), false, 2.0)
			# Пышные складки колпака
			ci.draw_circle(Vector2(head_x - 22, head_y - 82), 22.0, Color(0.98, 0.98, 1.0))
			ci.draw_circle(Vector2(head_x, head_y - 92), 25.0, Color(0.98, 0.98, 1.0))
			ci.draw_circle(Vector2(head_x + 22, head_y - 82), 22.0, Color(0.98, 0.98, 1.0))
		&"homeless":
			# Теплая вязаная шапка и седая борода бродяги
			var beanie: PackedVector2Array = [
				Vector2(head_x - 44, head_y - 26),
				Vector2(head_x - 34, head_y - 58),
				Vector2(head_x + 34, head_y - 58),
				Vector2(head_x + 44, head_y - 26)
			]
			ci.draw_colored_polygon(beanie, Color(0.40, 0.38, 0.36))
			ci.draw_polyline(beanie, Color(0.28, 0.26, 0.24), 2.0)
			# Борода
			var beard: PackedVector2Array = [
				Vector2(head_x - 26, head_y + 16),
				Vector2(head_x + 26, head_y + 16),
				Vector2(head_x + 20, head_y + 45),
				Vector2(head_x, head_y + 54),
				Vector2(head_x - 20, head_y + 45)
			]
			ci.draw_colored_polygon(beard, Color(0.75, 0.75, 0.78))
		&"grandma":
			# Пучок волос на макушке и очки
			ci.draw_circle(Vector2(head_x, head_y - 58), 18.0, hair_color)
			ci.draw_circle(Vector2(head_x, head_y - 58), 18.0, hair_color.darkened(0.2), false, 2.0)
			# Тонкие золотые очки на носу
			ci.draw_arc(Vector2(head_x - 16, eye_y + 4), 11.0, 0.0, TAU, 14, Color(0.85, 0.72, 0.30), 2.0)
			ci.draw_arc(Vector2(head_x + 16, eye_y + 4), 11.0, 0.0, TAU, 14, Color(0.85, 0.72, 0.30), 2.0)
			ci.draw_line(Vector2(head_x - 5, eye_y + 4), Vector2(head_x + 5, eye_y + 4), Color(0.85, 0.72, 0.30), 2.0)
		&"schoolboy":
			# Веснушки на щеках
			for offset in [Vector2(-24, 12), Vector2(-20, 15), Vector2(-16, 12), Vector2(16, 12), Vector2(20, 15), Vector2(24, 12)]:
				ci.draw_circle(Vector2(head_x, head_y) + offset, 2.0, Color(0.65, 0.40, 0.25))
		&"skater":
			# Наушники на шее
			ci.draw_arc(Vector2(head_x, head_y + 42), 34.0, 0.2, PI - 0.2, 16, Color(0.18, 0.18, 0.22), 6.0)
			ci.draw_circle(Vector2(head_x - 30, head_y + 44), 10.0, Color(0.85, 0.20, 0.20))
			ci.draw_circle(Vector2(head_x + 30, head_y + 44), 10.0, Color(0.85, 0.20, 0.20))


## Эффекты реакции (летающие сердечки или пар/капли)
func _draw_reaction_effects(ci: CanvasItem, center: Vector2) -> void:
	var head_y: float = center.y - 110.0
	var head_x: float = center.x
	var t: float = delivery_reaction_time

	if delivery_success:
		# Вылетающие сердечки, сверкающие золотые звездочки и праздничные искорки от восторга
		var heart_positions: Array[Vector2] = [
			Vector2(head_x - 55, head_y - 40 - fmod(t * 35.0, 50.0)),
			Vector2(head_x + 55, head_y - 45 - fmod(t * 38.0 + 15.0, 50.0)),
			Vector2(head_x - 18, head_y - 65 - fmod(t * 44.0 + 25.0, 55.0)),
			Vector2(head_x + 22, head_y - 75 - fmod(t * 40.0 + 35.0, 55.0)),
			Vector2(head_x - 42, head_y - 85 - fmod(t * 32.0 + 10.0, 50.0)),
			Vector2(head_x + 46, head_y - 95 - fmod(t * 36.0 + 20.0, 50.0))
		]
		for idx in range(heart_positions.size()):
			var h_pos: Vector2 = heart_positions[idx]
			var alpha: float = clampf(1.0 - (head_y - h_pos.y) / 95.0, 0.0, 1.0)
			if alpha <= 0.0:
				continue

			if idx % 3 == 1:
				# Сияющая золотая звездочка
				var star_col: Color = Color(1.0, 0.88, 0.25, alpha)
				ci.draw_circle(h_pos, 5.5, star_col)
				ci.draw_line(h_pos - Vector2(8, 0), h_pos + Vector2(8, 0), star_col, 2.5)
				ci.draw_line(h_pos - Vector2(0, 8), h_pos + Vector2(0, 8), star_col, 2.5)
				# Диагональные лучики
				ci.draw_line(h_pos - Vector2(4, 4), h_pos + Vector2(4, 4), star_col, 1.5)
				ci.draw_line(h_pos - Vector2(-4, 4), h_pos + Vector2(-4, 4), star_col, 1.5)
			elif idx % 3 == 2:
				# Золотые крупинки-искорки радости
				var spark_col: Color = Color(1.0, 0.95, 0.45, alpha)
				ci.draw_circle(h_pos, 3.5, spark_col)
				ci.draw_circle(h_pos, 1.8, Color(1, 1, 1, alpha))
			else:
				# Сочное нежно-розовое сердечко
				var heart_col: Color = Color(1.0, 0.35, 0.48, alpha)
				ci.draw_circle(h_pos + Vector2(-3.5, -2.5), 5.0, heart_col)
				ci.draw_circle(h_pos + Vector2(3.5, -2.5), 5.0, heart_col)
				var tri: PackedVector2Array = [
					h_pos + Vector2(-8, 0),
					h_pos + Vector2(8, 0),
					h_pos + Vector2(0, 8.5)
				]
				ci.draw_colored_polygon(tri, heart_col)
	else:
		# Капли пота / пара от разочарования
		var drop_pos = Vector2(head_x + 48, head_y - 15 + fmod(t * 20.0, 25.0))
		ci.draw_circle(drop_pos, 4.5, Color(0.40, 0.70, 0.95, 0.85))
		var drop_tip: PackedVector2Array = [
			drop_pos + Vector2(-4, 0),
			drop_pos + Vector2(4, 0),
			drop_pos + Vector2(0, -6)
		]
		ci.draw_colored_polygon(drop_tip, Color(0.40, 0.70, 0.95, 0.85))


## Отрисовка полосы терпения посетителя
func _draw_patience_bar(ci: CanvasItem, center: Vector2) -> void:
	# Полоса рисуется на высоте ~225px (над головой клиента)
	var bar_width: float = 140.0
	var bar_height: float = 14.0
	var bar_x: float = center.x - bar_width * 0.5
	var bar_y: float = center.y - 195.0

	# 1. Тень под полосой
	var shadow_rect = Rect2(bar_x + 2, bar_y + 2, bar_width, bar_height)
	ci.draw_rect(shadow_rect, Color(0, 0, 0, 0.35))

	# 2. Темный фон шкалы
	var bg_rect = Rect2(bar_x, bar_y, bar_width, bar_height)
	ci.draw_rect(bg_rect, Color(0.16, 0.12, 0.10, 0.9))

	# 3. Градиентное заполнение полосы в зависимости от терпения
	# Зеленый (>60%) -> Желтый (30-60%) -> Красный (<30%)
	var fill_ratio: float = clampf(patience / 100.0, 0.0, 1.0)
	var fill_width: float = (bar_width - 4.0) * fill_ratio

	var fill_col: Color
	if patience > 60.0:
		var factor: float = (patience - 60.0) / 40.0
		fill_col = Color(0.92, 0.82, 0.18).lerp(Color(0.24, 0.82, 0.35), factor)
	elif patience > 25.0:
		var factor: float = (patience - 25.0) / 35.0
		fill_col = Color(0.90, 0.25, 0.18).lerp(Color(0.92, 0.82, 0.18), factor)
	else:
		# Мигает при критическом уровне терпения
		var pulse: float = absf(sin(Time.get_ticks_msec() * 0.008))
		fill_col = Color(0.90, 0.20, 0.18).lerp(Color(1.0, 0.55, 0.50), pulse * 0.5)

	if fill_width > 0.0:
		var fill_rect = Rect2(bar_x + 2, bar_y + 2, fill_width, bar_height - 4)
		ci.draw_rect(fill_rect, fill_col)
		# Верхний блик на полоске
		ci.draw_line(
			Vector2(bar_x + 2, bar_y + 3),
			Vector2(bar_x + 2 + fill_width, bar_y + 3),
			Color(1, 1, 1, 0.35),
			1.5
		)

	# 4. Рамка полосы терпения
	ci.draw_rect(bg_rect, Color(0.40, 0.30, 0.22), false, 2.0)

	# 5. Иконка часиков слева от полосы
	var icon_center = Vector2(bar_x - 12, bar_y + bar_height * 0.5)
	ci.draw_circle(icon_center, 7.0, Color(0.92, 0.85, 0.40))
	ci.draw_circle(icon_center, 5.5, Color.WHITE)
	# Стрелки часов
	ci.draw_line(icon_center, icon_center + Vector2(0, -3.5), Color(0.2, 0.15, 0.1), 1.5)
	ci.draw_line(icon_center, icon_center + Vector2(2.5, 0), Color(0.2, 0.15, 0.1), 1.5)
