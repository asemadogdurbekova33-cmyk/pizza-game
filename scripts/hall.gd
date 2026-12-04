class_name Hall
extends Node2D

## Hall — Главный зал пиццерии (вид за стойкой, горизонтальный формат 1280x720).
## Отрисовывает интерьер с ремонтом (кирпичные стены, плитка шашечкой, скатерти, декор стойки),
## кассу, банку для чаевых, растение, морскую рамку, посетителя, диалоговое окно и стрелку на кухню.

signal navigate_to_kitchen

# Дочерний узел посетителя
var customer: Node2D = null

# Текст заказа
var order_text: String = ""
var plain_text: String = ""
var show_plain: bool = false
var order_label: Label = null
var bubble_box: Rect2 = Rect2(350, 80, 840, 155)

# Результат подачи пиццы
const DELIVERY_DISPLAY_TIME: float = 3.0
var delivery_result: Dictionary = {}
var is_showing_delivery: bool = false
var delivery_timer: float = 0.0

# Области кнопок
var what_button_rect: Rect2 = Rect2(980, 190, 140, 45)
var serve_button_rect: Rect2 = Rect2(480, 640, 320, 58)
var arrow_kitchen_rect: Rect2 = Rect2(1190, 325, 70, 70)
var shop_button_rect: Rect2 = Rect2(1040, 12, 110, 38)
var recipe_book_button_rect: Rect2 = Rect2(1160, 12, 105, 38)

var is_hover_what: bool = false
var is_hover_serve: bool = false
var is_hover_arrow: bool = false
var is_hover_shop: bool = false
var is_hover_recipe_book: bool = false

# Позиция посетителя за стойкой
const CUSTOMER_POSITION: Vector2 = Vector2(250, 490)


func _ready() -> void:
	customer = get_node_or_null("Customer") as Customer
	if customer == null:
		customer = Customer.new()
		customer.name = "Customer"
		add_child(customer)

	customer.position = CUSTOMER_POSITION
	customer.is_drawn_by_parent = true
	customer.visible = false

	if GameManager:
		GameManager.state_changed.connect(_on_state_changed)
		GameManager.customer_served.connect(_on_customer_served)
		GameManager.day_started.connect(_on_day_started)
		GameManager.order_started.connect(_on_order_started)

	# Настройка метки текста заказа с автоматическим переносом строк (Word Wrap)
	order_label = Label.new()
	order_label.name = "OrderLabel"
	order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	order_label.add_theme_font_override("font", f)
	order_label.add_theme_font_size_override("font_size", 22)
	order_label.add_theme_color_override("font_color", Color("#3B281B")) # Контрастный теплый темно-коричневый цвет
	order_label.add_theme_constant_override("line_spacing", 8)
	add_child(order_label)

	_load_current_order()


func _process(delta: float) -> void:
	if is_showing_delivery:
		delivery_timer += delta
		if delivery_timer >= DELIVERY_DISPLAY_TIME:
			is_showing_delivery = false
			delivery_timer = 0.0
			delivery_result = {}
			_update_order_display()
			if GameManager:
				if GameManager.customers_served_today >= GameManager.max_customers_per_day:
					GameManager.end_day()
				else:
					GameManager.start_new_order()
			queue_redraw()

	var m_pos: Vector2 = get_local_mouse_position()
	var h_what: bool = what_button_rect.has_point(m_pos) and _can_ask_what()
	var h_serve: bool = serve_button_rect.has_point(m_pos) and _can_serve()
	var h_arrow: bool = arrow_kitchen_rect.has_point(m_pos) and not is_showing_delivery
	var h_shop: bool = shop_button_rect.has_point(m_pos)

	if h_what != is_hover_what or h_serve != is_hover_serve or h_arrow != is_hover_arrow or h_shop != is_hover_shop:
		is_hover_what = h_what
		is_hover_serve = h_serve
		is_hover_arrow = h_arrow
		is_hover_shop = h_shop
		queue_redraw()


func _draw() -> void:
	# 1. Задний план: стены, окно на улицу, пол и столики
	_draw_interior_background()

	# 2. Клиент (рисуется за прилавком)
	if _should_show_customer() and customer:
		customer.draw_customer(self, CUSTOMER_POSITION)

	# 3. Прилавок (стойка) поверх клиента
	_draw_counter()

	# 4. Предметы на стойке (касса, банка для чаевых, растение, морская рамка, специи)
	_draw_counter_items()

	# 5. Диалоговое окно с заказом клиента
	if _should_show_speech_bubble():
		_draw_speech_bubble()

	# 6. Всплывающее окно результата подачи пиццы
	if is_showing_delivery:
		_draw_delivery_overlay()

	# 7. Кнопка "Подать пиццу"
	if _can_serve():
		_draw_serve_button()

	# 8. Стрелка перехода на кухню
	if not is_showing_delivery:
		_draw_kitchen_arrow()

	# 9. Верхний HUD (День, время, терпение, деньги, кристаллы)
	_draw_top_hud()


## 1. Задний план пиццерии с учетом купленного ремонта
func _draw_interior_background() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0

	var has_brick: bool = GameManager and GameManager.is_upgraded("renovation_brick_wall")
	var has_checker: bool = GameManager and GameManager.is_upgraded("renovation_checker_floor")
	var has_tables: bool = GameManager and GameManager.is_upgraded("renovation_tables")
	var has_neon: bool = GameManager and GameManager.is_upgraded("renovation_neon")

	# Базовый цвет стены
	var wall_color: Color = Color(0.85, 0.78, 0.70)
	draw_rect(Rect2(0, 0, sw, sh), wall_color)

	# Большое панорамное окно в центре
	var win_rect: Rect2 = Rect2(260, 40, 760, 360)
	# Улица за окном: небо и город
	draw_rect(win_rect, Color(0.68, 0.84, 0.95))
	# Дома за окном
	draw_rect(Rect2(280, 180, 160, 220), Color(0.55, 0.60, 0.68))
	draw_rect(Rect2(520, 140, 200, 260), Color(0.62, 0.58, 0.65))
	draw_rect(Rect2(800, 200, 180, 200), Color(0.70, 0.65, 0.60))
	# Дерево за окном
	draw_circle(Vector2(480, 260), 45.0, Color(0.35, 0.68, 0.35))
	draw_circle(Vector2(510, 240), 55.0, Color(0.28, 0.60, 0.28))
	# Тротуар и дорога
	draw_rect(Rect2(260, 340, 760, 60), Color(0.75, 0.75, 0.75))

	# Оконная рама
	draw_rect(win_rect, Color(0.45, 0.32, 0.22), false, 12.0)
	draw_line(Vector2(640, 40), Vector2(640, 400), Color(0.45, 0.32, 0.22), 8.0)
	draw_line(Vector2(260, 220), Vector2(1020, 220), Color(0.45, 0.32, 0.22), 8.0)

	# Стены слева и справа: кирпичная кладка, уютные обои или штукатурка
	var has_cozy_wallpaper: bool = (GameManager and GameManager.is_upgraded("decor_cozy_wallpaper"))
	if has_brick:
		_draw_brick_column(Rect2(0, 0, 260, 500))
		_draw_brick_column(Rect2(1020, 0, 260, 500))
	elif has_cozy_wallpaper:
		# Нежные пастельно-сливочные обои с полосками
		draw_rect(Rect2(0, 0, 260, 500), Color(0.98, 0.94, 0.88))
		draw_rect(Rect2(1020, 0, 260, 500), Color(0.98, 0.94, 0.88))
		for p_x in range(15, 260, 25):
			draw_line(Vector2(float(p_x), 0), Vector2(float(p_x), 500), Color(0.92, 0.86, 0.80), 2.0)
		for p_x in range(1035, 1280, 25):
			draw_line(Vector2(float(p_x), 0), Vector2(float(p_x), 500), Color(0.92, 0.86, 0.80), 2.0)
		draw_line(Vector2(260, 0), Vector2(260, 500), Color(0.82, 0.76, 0.68), 4.0)
		draw_line(Vector2(1020, 0), Vector2(1020, 500), Color(0.82, 0.76, 0.68), 4.0)
	else:
		# Обычные стены с легкими панелями
		draw_rect(Rect2(0, 0, 260, 500), Color(0.88, 0.82, 0.74))
		draw_rect(Rect2(1020, 0, 260, 500), Color(0.88, 0.82, 0.74))
		draw_line(Vector2(260, 0), Vector2(260, 500), Color(0.75, 0.70, 0.62), 4.0)
		draw_line(Vector2(1020, 0), Vector2(1020, 500), Color(0.75, 0.70, 0.62), 4.0)

	# Неоновая вывеска над окном (если куплена)
	if has_neon:
		var neon_rect: Rect2 = Rect2(520, 48, 240, 42)
		draw_rect(neon_rect, Color(0.1, 0.1, 0.15, 0.85))
		draw_rect(neon_rect, Color(1.0, 0.25, 0.45), false, 3.0)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(520, 78), "★ PIZZA ★", HORIZONTAL_ALIGNMENT_CENTER, 240, 22, Color(1.0, 0.4, 0.6))

	# Пол зала (y: 390..720)
	var floor_y: float = 390.0
	if has_checker:
		_draw_checker_floor(floor_y)
	else:
		# Обычный светлый деревянный паркет
		draw_rect(Rect2(0, floor_y, sw, sh - floor_y), Color(0.78, 0.68, 0.55))
		for p_y in range(int(floor_y), 520, 22):
			draw_line(Vector2(0, float(p_y)), Vector2(sw, float(p_y)), Color(0.70, 0.60, 0.48), 1.5)

	# Столики в зале ресторана (показываются ТОЛЬКО если куплены в магазине за деньги)
	if has_tables:
		_draw_dining_tables(true)


## Отрисовка кирпичной колонны (как на скриншоте 1)
func _draw_brick_column(box: Rect2) -> void:
	draw_rect(box, Color(0.72, 0.32, 0.25))
	var brick_h: float = 24.0
	var brick_w: float = 52.0
	var mortar_col: Color = Color(0.88, 0.82, 0.76)

	var y: float = box.position.y
	var row: int = 0
	while y < box.position.y + box.size.y:
		draw_line(Vector2(box.position.x, y), Vector2(box.position.x + box.size.x, y), mortar_col, 2.0)
		var offset_x: float = 26.0 if (row % 2 == 1) else 0.0
		var x: float = box.position.x + offset_x
		while x < box.position.x + box.size.x:
			draw_line(Vector2(x, y), Vector2(x, y + brick_h), mortar_col, 2.0)
			x += brick_w
		y += brick_h
		row += 1


## Отрисовка шахматного пола (как на скриншоте 1)
func _draw_checker_floor(start_y: float) -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var col1: Color = Color(0.96, 0.86, 0.84) # Нежно-розовая плитка
	var col2: Color = Color(0.98, 0.96, 0.94) # Белая плитка

	draw_rect(Rect2(0, start_y, sw, sh - start_y), col2)

	var tile_size: float = 46.0
	var rows: int = int((sh - start_y) / tile_size) + 1
	var cols: int = int(sw / tile_size) + 1

	for r in range(rows):
		for c in range(cols):
			if (r + c) % 2 == 0:
				var t_box: Rect2 = Rect2(float(c) * tile_size, start_y + float(r) * tile_size, tile_size, tile_size)
				draw_rect(t_box, col1)
				draw_rect(t_box, Color(0.88, 0.78, 0.75), false, 1.0)


## Отрисовка столиков ресторана
func _draw_dining_tables(with_tablecloths: bool) -> void:
	var table_positions: Array[Vector2] = [
		Vector2(400, 420),
		Vector2(640, 430),
		Vector2(880, 415)
	]

	for t_pos in table_positions:
		# Стулья по бокам
		draw_rect(Rect2(t_pos.x - 70, t_pos.y - 45, 20, 60), Color(0.42, 0.28, 0.18))
		draw_rect(Rect2(t_pos.x + 50, t_pos.y - 45, 20, 60), Color(0.42, 0.28, 0.18))

		# Столешница
		var t_rect: Rect2 = Rect2(t_pos.x - 55, t_pos.y - 20, 110, 50)
		if with_tablecloths:
			# Красивая красная скатерть со свисающими краями (как на скриншоте 1)
			draw_rect(t_rect, Color(0.85, 0.35, 0.35))
			draw_rect(Rect2(t_pos.x - 55, t_pos.y + 15, 110, 15), Color(0.72, 0.25, 0.25))
			# Складки скатерти
			draw_line(Vector2(t_pos.x - 20, t_pos.y - 15), Vector2(t_pos.x - 20, t_pos.y + 28), Color(0.92, 0.45, 0.45), 2.0)
			draw_line(Vector2(t_pos.x + 20, t_pos.y - 15), Vector2(t_pos.x + 20, t_pos.y + 28), Color(0.92, 0.45, 0.45), 2.0)
		else:
			# Обычный деревянный стол без скатерти
			draw_rect(t_rect, Color(0.55, 0.38, 0.24))
			draw_rect(t_rect, Color(0.40, 0.28, 0.16), false, 3.0)

		# Ножка стола
		draw_rect(Rect2(t_pos.x - 8, t_pos.y + 30, 16, 25), Color(0.35, 0.24, 0.15))


## 3. Отрисовка барной стойки (прилавка)
func _draw_counter() -> void:
	var sw: float = 1280.0
	var counter_top_y: float = 490.0
	var counter_h: float = 230.0

	# Верхняя полированная панель стойки (светло-серая/мраморная, как на скриншоте 1)
	draw_rect(Rect2(0, counter_top_y, sw, 35), Color(0.88, 0.88, 0.92))
	draw_line(Vector2(0, counter_top_y), Vector2(sw, counter_top_y), Color(1.0, 1.0, 1.0), 2.5)
	draw_line(Vector2(0, counter_top_y + 35), Vector2(sw, counter_top_y + 35), Color(0.75, 0.75, 0.80), 2.5)

	# Нижняя часть прилавка (панели)
	draw_rect(Rect2(0, counter_top_y + 35, sw, counter_h - 35), Color(0.78, 0.80, 0.86))
	# Декоративные вертикальные полосы
	for x in range(80, int(sw), 140):
		draw_line(Vector2(float(x), counter_top_y + 35), Vector2(float(x), 720), Color(0.70, 0.72, 0.78), 2.0)


## 4. Отрисовка предметов на прилавке (со скриншота 1: крупные, сочные, уютные элементы)
func _draw_counter_items() -> void:
	var has_mirror: bool = GameManager and GameManager.is_upgraded("renovation_mirror")
	var has_plant: bool = GameManager and GameManager.is_upgraded("renovation_plant")
	var has_jar: bool = GameManager and GameManager.is_upgraded("renovation_tip_jar")

	# 1. Кассовый аппарат слева (увеличен)
	_draw_cash_register(Vector2(55, 450))

	# 2. Банка для чаевых (Tip Jar)
	_draw_tip_jar(Vector2(175, 490), has_jar)

	# 3. Кот-манеки (если куплен)
	if GameManager and GameManager.is_upgraded("decor_maneki_cat"):
		_draw_maneki_cat(Vector2(255, 470))

	# 4. Баночка со специями / перцем
	_draw_spice_shaker(Vector2(595, 495))

	# 5. Вазочка с цветами (если куплена)
	if GameManager and GameManager.is_upgraded("decor_flower_vase"):
		_draw_flower_vase(Vector2(645, 485))

	# 6. Цветочный горшок (Plant: баклажан как на скриншоте 3)
	_draw_plant_pot(Vector2(715, 480), has_plant)

	# 7. Планшет заказов на стойке со скриншота 3
	_draw_shell_stand(Vector2(880, 440), has_mirror)


## Кассовый аппарат (увеличенный винтажный кассовый аппарат)
func _draw_cash_register(pos: Vector2) -> void:
	# Корпус кассы
	draw_rect(Rect2(pos.x, pos.y + 22, 105, 58), Color(0.32, 0.34, 0.38))
	draw_rect(Rect2(pos.x, pos.y + 22, 105, 58), Color(0.22, 0.24, 0.28), false, 2.5)
	# Экран кассы
	draw_rect(Rect2(pos.x + 12, pos.y, 80, 28), Color(0.20, 0.22, 0.25))
	draw_rect(Rect2(pos.x + 16, pos.y + 4, 72, 20), Color(0.65, 0.88, 0.65))
	# Кнопки кассы
	for r in range(3):
		for c in range(4):
			draw_rect(Rect2(pos.x + 10 + float(c) * 22, pos.y + 30 + float(r) * 14, 16, 9), Color(0.55, 0.58, 0.62))


## Банка для чаевых (увеличенная прозрачная банка с монетками и купюрами)
func _draw_tip_jar(pos: Vector2, is_premium: bool) -> void:
	# Стеклянная банка
	var jar_rect: Rect2 = Rect2(pos.x, pos.y, 58, 62)
	draw_rect(jar_rect, Color(0.85, 0.92, 0.98, 0.65))
	draw_rect(jar_rect, Color(0.55, 0.70, 0.85), false, 2.5)
	# Горлышко
	draw_rect(Rect2(pos.x + 6, pos.y - 8, 46, 8), Color(0.65, 0.75, 0.85))

	# Монеты и купюры внутри
	draw_rect(Rect2(pos.x + 10, pos.y + 30, 38, 22), Color(0.35, 0.75, 0.40)) # Купюра
	draw_circle(pos + Vector2(20, 26), 6.5, Color(1.0, 0.85, 0.2)) # Золотая монетка
	draw_circle(pos + Vector2(38, 28), 6.0, Color(0.9, 0.9, 0.9)) # Серебряная монетка

	if is_premium:
		# Золотая табличка TIPS
		draw_rect(Rect2(pos.x + 8, pos.y + 14, 42, 13), Color(1.0, 0.82, 0.2))


## Вазочка с цветами на прилавке (увеличенная и выразительная)
func _draw_flower_vase(pos: Vector2) -> void:
	var vase_style: StyleBoxFlat = StyleBoxFlat.new()
	vase_style.bg_color = Color(0.60, 0.85, 0.82)
	vase_style.border_color = Color(0.35, 0.60, 0.58)
	vase_style.set_border_width_all(2)
	vase_style.corner_radius_bottom_left = 14
	vase_style.corner_radius_bottom_right = 14
	vase_style.corner_radius_top_left = 6
	vase_style.corner_radius_top_right = 6
	draw_style_box(vase_style, Rect2(pos.x, pos.y, 42, 48))

	# Стебельки тюльпанов
	draw_line(pos + Vector2(21, 4), pos + Vector2(12, -22), Color(0.35, 0.68, 0.32), 3.5)
	draw_line(pos + Vector2(21, 4), pos + Vector2(30, -25), Color(0.35, 0.68, 0.32), 3.5)

	# Бутоны цветов (тюльпаны)
	draw_circle(pos + Vector2(11, -24), 9.0, Color(0.96, 0.42, 0.55))
	draw_circle(pos + Vector2(31, -26), 9.5, Color(1.0, 0.85, 0.30))


## Японский кот-манеки (Maneki-neko), машущий лапкой (крупный и заметный)
func _draw_maneki_cat(pos: Vector2) -> void:
	# Белое керамическое тельце котика
	var body_style: StyleBoxFlat = StyleBoxFlat.new()
	body_style.bg_color = Color(0.98, 0.98, 0.98)
	body_style.border_color = Color(0.72, 0.70, 0.68)
	body_style.set_border_width_all(2)
	body_style.corner_radius_bottom_left = 16
	body_style.corner_radius_bottom_right = 16
	body_style.corner_radius_top_left = 12
	body_style.corner_radius_top_right = 12
	draw_style_box(body_style, Rect2(pos.x, pos.y + 14, 48, 52))

	# Голова котика
	draw_circle(pos + Vector2(24, 14), 20.0, Color(0.98, 0.98, 0.98))
	draw_circle(pos + Vector2(24, 14), 20.0, Color(0.72, 0.70, 0.68), false, 2.0)

	# Ушки с розовой серединкой
	draw_circle(pos + Vector2(11, -1), 5.5, Color(0.96, 0.65, 0.75))
	draw_circle(pos + Vector2(37, -1), 5.5, Color(0.96, 0.65, 0.75))

	# Красный ошейник и золотой колокольчик
	draw_line(pos + Vector2(10, 26), pos + Vector2(38, 26), Color(0.85, 0.22, 0.20), 5.0)
	draw_circle(pos + Vector2(24, 29), 4.5, Color(1.0, 0.85, 0.25))

	# Мордочка: глазки-дуги и носик
	draw_arc(pos + Vector2(18, 13), 3.5, PI, TAU, 8, Color(0.25, 0.20, 0.18), 1.8)
	draw_arc(pos + Vector2(30, 13), 3.5, PI, TAU, 8, Color(0.25, 0.20, 0.18), 1.8)
	draw_circle(pos + Vector2(24, 17), 2.0, Color(0.95, 0.45, 0.55))

	# Машущая лапка (анимированное покачивание)
	var wave_offset: float = sin(Time.get_ticks_msec() * 0.005) * 5.0
	var paw_pos: Vector2 = pos + Vector2(44, 12 + wave_offset)
	draw_circle(paw_pos, 6.5, Color(0.98, 0.98, 0.98))
	draw_circle(paw_pos, 6.5, Color(0.72, 0.70, 0.68), false, 1.8)
	draw_circle(paw_pos, 3.2, Color(0.96, 0.65, 0.75))

	# Золотая монета кобан в другой лапке
	draw_circle(pos + Vector2(8, 38), 8.0, Color(1.0, 0.82, 0.20))


## Отрисовка баночки для специй
func _draw_spice_shaker(pos: Vector2) -> void:
	var shaker_style: StyleBoxFlat = StyleBoxFlat.new()
	shaker_style.bg_color = Color(0.92, 0.92, 0.96, 0.75)
	shaker_style.border_color = Color(0.58, 0.58, 0.64)
	shaker_style.set_border_width_all(2)
	shaker_style.set_corner_radius_all(10)
	draw_style_box(shaker_style, Rect2(pos.x, pos.y, 28, 44))

	# Специи внутри
	var spice_inner: StyleBoxFlat = StyleBoxFlat.new()
	spice_inner.bg_color = Color(0.92, 0.80, 0.48)
	spice_inner.set_corner_radius_all(6)
	draw_style_box(spice_inner, Rect2(pos.x + 4, pos.y + 12, 20, 26))

	# Округлая крышечка
	var cap_style: StyleBoxFlat = StyleBoxFlat.new()
	cap_style.bg_color = Color(0.75, 0.76, 0.82)
	cap_style.border_color = Color(0.55, 0.56, 0.62)
	cap_style.set_border_width_all(1)
	cap_style.set_corner_radius_all(5)
	draw_style_box(cap_style, Rect2(pos.x + 2, pos.y - 8, 24, 9))


## Растение в цветочном горшке (баклажан как на скриншоте 3 — увеличенное и пышное)
func _draw_plant_pot(pos: Vector2, has_plant_bought: bool) -> void:
	# Керамический горшок со скругленными краями
	var pot_box: Rect2 = Rect2(pos.x + 4, pos.y + 8, 66, 52)
	var pot_style: StyleBoxFlat = StyleBoxFlat.new()
	pot_style.bg_color = Color(0.58, 0.52, 0.52)
	pot_style.border_color = Color(0.38, 0.32, 0.32)
	pot_style.set_border_width_all(2)
	pot_style.set_corner_radius_all(10)
	draw_style_box(pot_style, pot_box)

	# Ободок горшка
	var rim_style: StyleBoxFlat = StyleBoxFlat.new()
	rim_style.bg_color = Color(0.64, 0.58, 0.58)
	rim_style.border_color = Color(0.38, 0.32, 0.32)
	rim_style.set_border_width_all(2)
	rim_style.set_corner_radius_all(8)
	draw_style_box(rim_style, Rect2(pos.x + 1, pos.y + 1, 72, 12))

	# Стебельки
	draw_line(pos + Vector2(37, 6), pos + Vector2(37, -26), Color(0.24, 0.52, 0.26), 5.0)
	draw_line(pos + Vector2(37, -10), pos + Vector2(18, -20), Color(0.24, 0.52, 0.26), 4.0)
	draw_line(pos + Vector2(37, -14), pos + Vector2(56, -24), Color(0.24, 0.52, 0.26), 4.0)

	# Округлые зеленые листики
	draw_circle(pos + Vector2(16, -28), 18.0, Color(0.38, 0.72, 0.35))
	draw_circle(pos + Vector2(58, -30), 18.0, Color(0.38, 0.72, 0.35))
	draw_circle(pos + Vector2(37, -38), 20.0, Color(0.44, 0.78, 0.40))

	# Милые фиолетовые плоды баклажанчиков (со скриншота 3)
	draw_circle(pos + Vector2(20, -10), 12.0, Color(0.38, 0.20, 0.55))
	draw_circle(pos + Vector2(20, -10), 12.0, Color(0.22, 0.12, 0.35), false, 2.5)
	draw_circle(pos + Vector2(54, -8), 12.0, Color(0.38, 0.20, 0.55))
	draw_circle(pos + Vector2(54, -8), 12.0, Color(0.22, 0.12, 0.35), false, 2.5)


## Планшет заказов на стойке со скриншота 3 (крупный iPad)
func _draw_shell_stand(pos: Vector2, _is_unlocked: bool) -> void:
	var tablet_rect: Rect2 = Rect2(pos.x, pos.y, 130, 175)
	var tab_style: StyleBoxFlat = StyleBoxFlat.new()
	tab_style.bg_color = Color(0.98, 0.96, 0.94)
	tab_style.border_color = Color(0.42, 0.32, 0.28)
	tab_style.set_border_width_all(3)
	tab_style.set_corner_radius_all(16)
	draw_style_box(tab_style, tablet_rect)

	# Экран планшета
	var scr_style: StyleBoxFlat = StyleBoxFlat.new()
	scr_style.bg_color = Color(0.94, 0.95, 0.98)
	scr_style.border_color = Color(0.80, 0.82, 0.86)
	scr_style.set_border_width_all(2)
	scr_style.set_corner_radius_all(10)
	draw_style_box(scr_style, Rect2(pos.x + 12, pos.y + 14, 106, 134))

	# Кнопка Home внизу планшета
	draw_circle(Vector2(pos.x + 65, pos.y + 160), 7.0, Color(0.75, 0.76, 0.80))
	draw_circle(Vector2(pos.x + 65, pos.y + 160), 7.0, Color(0.42, 0.32, 0.28), false, 1.5)

	# Боковые черные держатели подставки
	var clamp_style: StyleBoxFlat = StyleBoxFlat.new()
	clamp_style.bg_color = Color(0.25, 0.22, 0.25)
	clamp_style.set_corner_radius_all(4)
	draw_style_box(clamp_style, Rect2(pos.x - 5, pos.y + 65, 8, 24))
	draw_style_box(clamp_style, Rect2(pos.x + 107, pos.y + 65, 8, 24))


## 5. Диалоговое окно заказа (стиль крафтовой бумаги/сливок со скриншотов Good Pizza, Great Pizza)
func _draw_speech_bubble() -> void:
	if not _should_show_speech_bubble():
		return

	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font

	# Мягкая теплая тень карточки заказа
	var shadow_rect: Rect2 = Rect2(bubble_box.position + Vector2(2, 5), bubble_box.size)
	var shadow_style: StyleBoxFlat = StyleBoxFlat.new()
	shadow_style.bg_color = Color(0.29, 0.21, 0.15, 0.14)
	shadow_style.set_corner_radius_all(16)
	draw_style_box(shadow_style, shadow_rect)

	# Фон диалога: цвет сливок / крафтовой бумаги #FDF6E3 с мягкой коричневой обводкой #D4B996 и скруглением 16px
	var bubble_style: StyleBoxFlat = StyleBoxFlat.new()
	bubble_style.bg_color = Color("#FDF6E3")
	bubble_style.border_color = Color("#D4B996")
	bubble_style.set_border_width_all(3)
	bubble_style.set_corner_radius_all(16)
	draw_style_box(bubble_style, bubble_box)

	# Хвостик бабла к голове клиента
	var tail: PackedVector2Array = [
		Vector2(bubble_box.position.x + 35, bubble_box.position.y + bubble_box.size.y - 3),
		Vector2(bubble_box.position.x - 22, bubble_box.position.y + bubble_box.size.y + 36),
		Vector2(bubble_box.position.x + 85, bubble_box.position.y + bubble_box.size.y - 3)
	]
	draw_colored_polygon(tail, Color("#FDF6E3"))
	draw_line(tail[0], tail[1], Color("#D4B996"), 3.0)
	draw_line(tail[1], tail[2], Color("#D4B996"), 3.0)

	# Кнопка "Что?" (объемная кнопка сырного желтого / терракотового теплого оттенка)
	if _can_ask_what():
		var btn_base: Color = Color(0.92, 0.65, 0.24) if not is_hover_what else Color(0.98, 0.72, 0.30)
		var btn_bottom_shadow: Rect2 = Rect2(what_button_rect.position + Vector2(0, 3), what_button_rect.size)
		var shadow_s: StyleBoxFlat = StyleBoxFlat.new()
		shadow_s.bg_color = Color(0.65, 0.40, 0.12)
		shadow_s.set_corner_radius_all(12)
		draw_style_box(shadow_s, btn_bottom_shadow)

		var btn_style: StyleBoxFlat = StyleBoxFlat.new()
		btn_style.bg_color = btn_base
		btn_style.border_color = Color("#4A3525")
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(12)
		draw_style_box(btn_style, what_button_rect)
		draw_string(font, Vector2(what_button_rect.position.x, what_button_rect.position.y + 25), "Что? (Пояснить)", HORIZONTAL_ALIGNMENT_CENTER, what_button_rect.size.x, 14, Color("#4A3525"))


func _update_order_display() -> void:
	if not order_label:
		return

	var should_show: bool = _should_show_speech_bubble()
	order_label.visible = should_show
	if not should_show:
		return

	var text_to_show: String = plain_text if show_plain else order_text
	order_label.text = text_to_show

	# Динамически рассчитываем высоту текстового облачка без overflow
	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	var label_width: float = 620.0
	var line_count: int = 1
	if font:
		var total_text_w: float = font.get_string_size(text_to_show, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		line_count = maxi(1, int(ceil(total_text_w / (label_width - 20.0))))

	var bubble_h: float = maxf(140.0, float(line_count * 32 + 55))
	bubble_box = Rect2(350, 75, 840, bubble_h)
	order_label.position = Vector2(380, 95)
	order_label.size = Vector2(label_width, bubble_h - 35)

	# Положение кнопки 'Что?' привязано к нижнему правому углу окна
	what_button_rect = Rect2(bubble_box.position.x + bubble_box.size.x - 175, bubble_box.position.y + bubble_box.size.y - 48, 155, 38)


## 6. Всплывающее окно оценки доставки (карточка цвета крафтовой бумаги/сливок)
func _draw_delivery_overlay() -> void:
	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	var d_rect: Rect2 = Rect2(320, 75, 640, 255)

	# Объемная тень
	var shadow_s: StyleBoxFlat = StyleBoxFlat.new()
	shadow_s.bg_color = Color(0.29, 0.21, 0.15, 0.16)
	shadow_s.set_corner_radius_all(16)
	draw_style_box(shadow_s, Rect2(d_rect.position + Vector2(2, 6), d_rect.size))

	# Карточка цвета сливок #FDF6E3 с рамкой #D4B996
	var card_s: StyleBoxFlat = StyleBoxFlat.new()
	card_s.bg_color = Color("#FDF6E3")
	card_s.border_color = Color("#D4B996")
	card_s.set_border_width_all(3)
	card_s.set_corner_radius_all(16)
	draw_style_box(card_s, d_rect)

	var score: float = delivery_result.get("score", 0.0)
	var payment: float = delivery_result.get("payment", 0.0)
	var tip: float = delivery_result.get("tip", 0.0)
	var issues: Array = delivery_result.get("issues", [])
	var compliment: String = delivery_result.get("compliment", "")
	var is_rush_bonus: bool = delivery_result.get("rush_bonus", false)

	var title: String = "Отличная пицца! 🍕" if score >= 0.75 else ("Неплохо!" if score >= 0.4 else "Клиент недоволен... 😞")
	var title_col: Color = Color(0.24, 0.58, 0.28) if score >= 0.75 else Color(0.78, 0.28, 0.22)
	draw_string(font, Vector2(d_rect.position.x, 115), title, HORIZONTAL_ALIGNMENT_CENTER, d_rect.size.x, 24, title_col)

	var reward_str: String = "Оплата: +$%.2f   Чаевые: +$%.2f" % [payment, tip]
	if is_rush_bonus:
		reward_str += " (⚡ x2 ЧАС ПИК!)"
	draw_string(font, Vector2(d_rect.position.x, 155), reward_str, HORIZONTAL_ALIGNMENT_CENTER, d_rect.size.x, 20, Color("#4A3525"))

	if is_rush_bonus:
		# Золотой бейдж супер-скорости
		var rush_badge: Rect2 = Rect2(d_rect.position.x + 40, 175, d_rect.size.x - 80, 26)
		var rb_s: StyleBoxFlat = StyleBoxFlat.new()
		rb_s.bg_color = Color(0.95, 0.75, 0.20)
		rb_s.set_corner_radius_all(8)
		draw_style_box(rb_s, rush_badge)
		draw_string(font, Vector2(rush_badge.position.x, rush_badge.position.y + 18), "⚡ ДВОЙНЫЕ ЧАЕВЫЕ ЗА СКОРОСТЬ В ЧАС ПИК! ⚡", HORIZONTAL_ALIGNMENT_CENTER, rush_badge.size.x, 12, Color("#4A3525"))

	elif GameManager and GameManager.day == 1 and GameManager.has_completed_opening:
		# Праздничный бейдж первого выполненного заказа
		var badge: Rect2 = Rect2(d_rect.position.x + 40, 175, d_rect.size.x - 80, 26)
		var badge_s: StyleBoxFlat = StyleBoxFlat.new()
		badge_s.bg_color = Color(0.96, 0.82, 0.35)
		badge_s.border_color = Color("#D4B996")
		badge_s.set_border_width_all(2)
		badge_s.set_corner_radius_all(8)
		draw_style_box(badge_s, badge)
		draw_string(font, Vector2(badge.position.x, badge.position.y + 18), "🎉 ПЕРВЫЙ ЗАКАЗ ВЫПОЛНЕН! ОБУЧЕНИЕ ЗАВЕРШЕНО! 🎉", HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 12, Color("#4A3525"))

	# Отзыв или комплимент клиента
	var review_y: float = 230.0
	if not issues.is_empty():
		var issue_str: String = "Отзыв: «%s»" % issues[0]
		draw_string(font, Vector2(d_rect.position.x + 20, review_y), issue_str, HORIZONTAL_ALIGNMENT_CENTER, d_rect.size.x - 40, 15, Color(0.80, 0.25, 0.20))
		if issues.size() > 1:
			var second_str: String = "«%s»" % issues[1]
			draw_string(font, Vector2(d_rect.position.x + 20, review_y + 24), second_str, HORIZONTAL_ALIGNMENT_CENTER, d_rect.size.x - 40, 14, Color(0.70, 0.35, 0.25))
	elif not compliment.is_empty():
		var comp_str: String = "Отзыв: «%s»" % compliment
		draw_string(font, Vector2(d_rect.position.x + 20, review_y), comp_str, HORIZONTAL_ALIGNMENT_CENTER, d_rect.size.x - 40, 15, Color(0.20, 0.58, 0.25))

	# Анимация летящих золотых монет к кассе
	var t: float = delivery_timer / DELIVERY_DISPLAY_TIME
	for i in range(5):
		var coin_t: float = clampf(t * 1.8 - float(i) * 0.12, 0.0, 1.0)
		var start_p: Vector2 = Vector2(640, 190)
		var end_p: Vector2 = Vector2(105, 490) # Касса
		var coin_pos: Vector2 = start_p.lerp(end_p, coin_t) + Vector2(0, -sin(coin_t * PI) * 90.0)
		draw_circle(coin_pos, 9.0, Color(1.0, 0.85, 0.25))
		draw_circle(coin_pos, 9.0, Color(0.85, 0.65, 0.15), false, 1.5)


## 7. Кнопка подачи пиццы (объемная теплая кнопка оливково-зеленого оттенка)
func _draw_serve_button() -> void:
	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	var col: Color = Color(0.32, 0.68, 0.38) if not is_hover_serve else Color(0.38, 0.78, 0.44)

	# Нижняя объемная тень кнопки
	var shadow_rect: Rect2 = Rect2(serve_button_rect.position + Vector2(0, 4), serve_button_rect.size)
	var shadow_style: StyleBoxFlat = StyleBoxFlat.new()
	shadow_style.bg_color = Color(0.18, 0.42, 0.22)
	shadow_style.set_corner_radius_all(16)
	draw_style_box(shadow_style, shadow_rect)

	var serve_style: StyleBoxFlat = StyleBoxFlat.new()
	serve_style.bg_color = col
	serve_style.border_color = Color("#D4B996")
	serve_style.set_border_width_all(3)
	serve_style.set_corner_radius_all(16)
	draw_style_box(serve_style, serve_button_rect)
	draw_string(font, Vector2(serve_button_rect.position.x, serve_button_rect.position.y + 38), "🍕 Подать пиццу клиенту!", HORIZONTAL_ALIGNMENT_CENTER, serve_button_rect.size.x, 20, Color("#FDF6E3"))


## 8. Стрелка перехода на кухню
func _draw_kitchen_arrow() -> void:
	var center: Vector2 = arrow_kitchen_rect.position + arrow_kitchen_rect.size * 0.5
	var bg_col: Color = Color(0.95, 0.75, 0.25) if not is_hover_arrow else Color(1.0, 0.85, 0.35)

	draw_circle(center, 33.0, bg_col)
	draw_circle(center, 33.0, Color(0.4, 0.28, 0.15), false, 3.0)

	# Стрелка вправо
	var tri: PackedVector2Array = [
		center + Vector2(18, 0),
		center + Vector2(-10, -18),
		center + Vector2(-10, 18)
	]
	draw_colored_polygon(tri, Color(0.35, 0.22, 0.12))

	# Подсказка во время обучения
	if GameManager and GameManager.is_tutorial_active:
		var font: Font = ThemeDB.fallback_font
		var hint_pos: Vector2 = center + Vector2(-120, -45 + sin(Time.get_ticks_msec() * 0.006) * 5.0)
		draw_rect(Rect2(hint_pos.x, hint_pos.y, 110, 28), Color(1.0, 0.85, 0.25))
		draw_rect(Rect2(hint_pos.x, hint_pos.y, 110, 28), Color(0.4, 0.28, 0.15), false, 1.5)
		draw_string(font, Vector2(hint_pos.x, hint_pos.y + 19), "👉 На кухню!", HORIZONTAL_ALIGNMENT_CENTER, 110, 13, Color(0.25, 0.18, 0.10))


## 9. Верхний HUD
func _draw_top_hud() -> void:
	var font: Font = ThemeDB.fallback_font
	var sw: float = 1280.0

	# Верхняя полупрозрачная плашка
	draw_rect(Rect2(0, 0, sw, 60), Color(0.12, 0.14, 0.18, 0.88))
	draw_line(Vector2(0, 60), Vector2(sw, 60), Color(0.25, 0.28, 0.35), 2.0)

	# 1. День и часы (со скриншота 1: "DAY: 48  7:15PM")
	var day_num: int = GameManager.day if GameManager else 1
	var time_str: String = GameManager.get_formatted_time() if GameManager else "12:00 PM"
	var day_time_text: String = "☀️ ДЕНЬ: %d   %s" % [day_num, time_str]
	draw_string(font, Vector2(30, 38), day_time_text, HORIZONTAL_ALIGNMENT_LEFT, 260, 18, Color(1.0, 0.90, 0.6))

	# 2. Терпение клиента (со скриншота 1: "😊 79%")
	var pat: float = GameManager.customer_patience if GameManager else 100.0
	var pat_str: String = "😊 %.0f%%" % pat
	var pat_col: Color = Color(0.35, 0.85, 0.4) if pat > 50.0 else (Color(0.95, 0.75, 0.2) if pat > 25.0 else Color(0.95, 0.25, 0.25))
	draw_string(font, Vector2(305, 38), pat_str, HORIZONTAL_ALIGNMENT_LEFT, 115, 18, pat_col)

	# 2.1 Индикатор события «Час пик» (25 секунд)
	if GameManager and GameManager.is_rush_hour:
		var r_time: float = GameManager.rush_timer
		var r_box: Rect2 = Rect2(430, 10, 205, 40)
		var is_urgent: bool = (r_time <= 8.0)
		var pulse: float = absf(sin(Time.get_ticks_msec() * 0.008))
		var bg_c: Color = Color(0.92, 0.25, 0.18) if is_urgent else Color(0.92, 0.65, 0.15)
		if is_urgent:
			bg_c = bg_c.lerp(Color(0.60, 0.08, 0.08), pulse)

		var r_style: StyleBoxFlat = StyleBoxFlat.new()
		r_style.bg_color = bg_c
		r_style.border_color = Color.WHITE
		r_style.set_border_width_all(2)
		r_style.set_corner_radius_all(10)
		draw_style_box(r_style, r_box)

		var timer_str: String = "⌛ ВРЕМЯ ВЫШЛО!" if r_time <= 0.0 else ("⚡ 25.0с (x2)" if r_time >= 24.5 else "⚡ %.1f с (x2)" % r_time)
		draw_string(font, Vector2(r_box.position.x, r_box.position.y + 26), timer_str, HORIZONTAL_ALIGNMENT_CENTER, r_box.size.x, 15, Color.WHITE)

	# 3. Деньги и Кристаллы (со скриншота 1: "💵 746.81   💎 76")
	var money_val: float = GameManager.money if GameManager else 120.0
	var gems_val: int = GameManager.gems if GameManager else 15
	var fin_str: String = "💵 $%.2f    💎 %d" % [money_val, gems_val]
	draw_string(font, Vector2(650, 38), fin_str, HORIZONTAL_ALIGNMENT_LEFT, 360, 20, Color(1.0, 0.88, 0.3))

	# 4. Кнопка магазина
	var shop_col: Color = Color(0.85, 0.55, 0.2) if not is_hover_shop else Color(0.95, 0.65, 0.25)
	draw_rect(shop_button_rect, shop_col)
	draw_rect(shop_button_rect, Color.WHITE, false, 2.0)
	draw_string(font, Vector2(shop_button_rect.position.x, shop_button_rect.position.y + 25), "🏪 Магазин", HORIZONTAL_ALIGNMENT_CENTER, shop_button_rect.size.x, 14, Color.WHITE)

	# 5. Иконка блокнота / Книга рецептов в углу экрана (со скриншотов)
	var book_col: Color = Color(0.72, 0.42, 0.22) if not is_hover_recipe_book else Color(0.85, 0.52, 0.28)
	var book_style: StyleBoxFlat = StyleBoxFlat.new()
	book_style.bg_color = book_col
	book_style.border_color = Color("#FDF6E3")
	book_style.set_border_width_all(2)
	book_style.set_corner_radius_all(10)
	draw_style_box(book_style, recipe_book_button_rect)
	draw_string(font, Vector2(recipe_book_button_rect.position.x, recipe_book_button_rect.position.y + 25), "📖 Рецепты", HORIZONTAL_ALIGNMENT_CENTER, recipe_book_button_rect.size.x, 14, Color.WHITE)


func _unhandled_input(event: InputEvent) -> void:
	if GameManager and GameManager.state != GameManager.State.CUSTOMER_ORDER and GameManager.state != GameManager.State.DELIVERY:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var pos: Vector2 = get_local_mouse_position()

		# Стрелка на кухню
		if arrow_kitchen_rect.has_point(pos) and not is_showing_delivery:
			navigate_to_kitchen.emit()
			get_viewport().set_input_as_handled()
			return

		# Кнопка 'Что?'
		if what_button_rect.has_point(pos) and _can_ask_what():
			if GameManager:
				plain_text = GameManager.ask_what()
				show_plain = true
				_update_order_display()
				queue_redraw()
			get_viewport().set_input_as_handled()
			return

		# Кнопка 'Подать пиццу'
		if serve_button_rect.has_point(pos) and _can_serve():
			_serve_pizza()
			get_viewport().set_input_as_handled()
			return

		# Кнопка 'Магазин'
		if shop_button_rect.has_point(pos):
			if GameManager:
				GameManager.change_state(GameManager.State.SHOP)
			get_viewport().set_input_as_handled()
			return

		# Кнопка блокнота / Книга рецептов
		if recipe_book_button_rect.has_point(pos):
			var main_node = get_parent()
			if main_node and main_node.has_node("RecipeBook"):
				main_node.get_node("RecipeBook").open_book()
			get_viewport().set_input_as_handled()
			return


func _serve_pizza() -> void:
	if GameManager == null:
		return
	delivery_result = GameManager.serve_pizza()
	is_showing_delivery = true
	delivery_timer = 0.0
	_update_order_display()

	var score: float = delivery_result.get("score", 0.0)
	if customer:
		customer.play_delivery_reaction(score)

	queue_redraw()


func _load_current_order() -> void:
	show_plain = false
	var c_id: StringName = &"regular"
	if GameManager and not GameManager.current_order.is_empty():
		order_text = GameManager.current_order.get("riddle_text", "")
		plain_text = GameManager.current_order.get("plain_text", "")
		c_id = GameManager.current_order.get("customer_id", &"regular")
	else:
		order_text = "Здравствуйте! Жду вашу лучшую пиццу!"
		plain_text = order_text

	if customer:
		if customer.has_method("set_character"):
			customer.set_character(c_id)
		else:
			customer.randomize_appearance()
	_update_order_display()
	queue_redraw()


func _can_ask_what() -> bool:
	return _should_show_speech_bubble() and not show_plain and not is_showing_delivery


func _can_serve() -> bool:
	if is_showing_delivery:
		return false
	if GameManager and GameManager.current_pizza:
		return GameManager.current_pizza.has_dough and (GameManager.current_pizza.is_baked or GameManager.current_pizza.in_box or GameManager.current_pizza.slice_count > 0)
	return false


func _should_show_customer() -> bool:
	return true


func _should_show_speech_bubble() -> bool:
	return not is_showing_delivery and (GameManager == null or GameManager.state == GameManager.State.CUSTOMER_ORDER)


func _on_state_changed(_old_s: int, new_s: int) -> void:
	if new_s == GameManager.State.CUSTOMER_ORDER and not is_showing_delivery:
		# Обновляем заказ только если не отображается окно вручения предыдущего заказа
		_update_order_display()
	_update_order_display()
	queue_redraw()


func _on_order_started(_order_dict: Dictionary) -> void:
	# Новый заказ пришел от GameManager!
	_load_current_order()


func _on_customer_served(_tip: float, _score: float) -> void:
	queue_redraw()


func _on_day_started(_d: int) -> void:
	_load_current_order()
