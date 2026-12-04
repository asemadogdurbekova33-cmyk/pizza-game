class_name Kitchen
extends Node2D

## Kitchen — Кухня пиццерии (горизонтальный альбомный формат 1280x720).
## Включает лотки с ингредиентами (2 вида теста с авто-пополнением, соус, сыр, колбаса и открываемые начинки),
## разделочный стол сборки, конвейерную печь со спид-апом (⏩) и стол нарезки с коробкой для пиццы.

signal navigate_to_hall

enum PizzaStage {
	ON_PREP_BOARD,      # На столе сборки
	IN_OVEN,            # В конвейерной печи
	ON_CUTTING_BOARD,   # На столе нарезки
	IN_BOX,             # В коробке
	SERVED              # Подана
}

var current_stage: PizzaStage = PizzaStage.ON_PREP_BOARD

# Выбранный инструмент / начинка: "" или "dough_white", "dough_wheat", "sauce", "cheese", "sausage", etc.
var selected_tool: StringName = &""

# Позиции основных станций кухни (в мировых координатах 1280x720)
const PREP_BOARD_CENTER: Vector2 = Vector2(240, 480)
const PREP_BOARD_RADIUS: float = 145.0

const CUTTING_BOARD_CENTER: Vector2 = Vector2(980, 480)
const CUTTING_BOARD_RADIUS: float = 135.0

const BOX_RECT: Rect2 = Rect2(1115, 360, 150, 150)
const TRASH_RECT: Rect2 = Rect2(1205, 535, 60, 80)

# Конвейерная печь (по центру: x=410..820, y=360..600)
const OVEN_RECT: Rect2 = Rect2(420, 360, 400, 240)
const OVEN_CHAMBER_RECT: Rect2 = Rect2(500, 350, 240, 240)

# Анимация печи
var oven_progress: float = 0.0 # 0.0 = вход, 0.5 = центр/жарка, 1.0 = выход
var oven_speed: float = 0.22   # Базовая скорость движения через печь
var is_fast_forward: bool = false
var oven_timer: float = 0.0

# Анимация раскатки теста
var dough_anim_progress: float = 1.0

# Всплывающее уведомление о готовности
var oven_ready_banner_timer: float = 0.0

# Анимация нанесения и нарезки
var is_drawing_sauce: bool = false
var last_sauce_draw_pos: Vector2 = Vector2.ZERO
var is_drawing_cheese: bool = false
var is_cutting: bool = false
var cut_start_pos: Vector2 = Vector2.ZERO
var cut_current_pos: Vector2 = Vector2.ZERO

# Частицы (сырные крошки и пар от горячей пиццы)
var cheese_particles: Array[Dictionary] = [] # [{pos: Vector2, vel: Vector2, alpha: float, life: float}]
var steam_particles: Array[Dictionary] = []  # [{pos: Vector2, vel: Vector2, size: float, alpha: float}]

# Области кнопок управления
var btn_to_oven_rect: Rect2 = Rect2(310, 635, 140, 45)
var btn_rebake_rect: Rect2 = Rect2(710, 635, 130, 45)
var btn_to_box_rect: Rect2 = Rect2(850, 635, 130, 45)
var btn_close_box_rect: Rect2 = Rect2(990, 635, 130, 45)
var btn_serve_rect: Rect2 = Rect2(1130, 635, 135, 45)
var btn_fast_forward_rect: Rect2 = Rect2(585, 555, 70, 36)
var arrow_hall_rect: Rect2 = Rect2(20, 15, 65, 50)

# Лотки ингредиентов в верхнем ряду (y: 80..230)
var tray_rects: Dictionary = {}

# Состояния наведения мыши
var hovered_btn: String = ""


func _ready() -> void:
	if GameManager:
		GameManager.state_changed.connect(_on_state_changed)
		GameManager.dough_restocked.connect(_on_dough_restocked)
		GameManager.customer_served.connect(_on_customer_served)

	_setup_trays()


func _on_customer_served(_tip: float, _score: float) -> void:
	current_stage = PizzaStage.ON_PREP_BOARD
	selected_tool = &""
	oven_progress = 0.0
	is_fast_forward = false
	is_drawing_sauce = false
	is_drawing_cheese = false
	is_cutting = false
	dough_anim_progress = 1.0
	queue_redraw()


func _setup_trays() -> void:
	tray_rects.clear()
	var start_x: float = 95.0
	var y: float = 85.0
	var w: float = 100.0
	var h: float = 120.0
	var gap: float = 14.0

	var list: Array[StringName] = [
		&"dough_white",
		&"dough_wheat",
		&"sauce",
		&"cheese",
		&"sausage",
		&"mushroom",
		&"olive",
		&"onion",
		&"pepper",
		&"bacon"
	]

	for i in range(list.size()):
		var t_name: StringName = list[i]
		tray_rects[t_name] = Rect2(start_x + float(i) * (w + gap), y, w, h)


func _process(delta: float) -> void:
	# Анимация раскатывания теста
	if dough_anim_progress < 1.0:
		dough_anim_progress = minf(1.0, dough_anim_progress + delta * 3.0)
		queue_redraw()

	if oven_ready_banner_timer > 0.0:
		oven_ready_banner_timer = maxf(0.0, oven_ready_banner_timer - delta)
		queue_redraw()

	# Обновление частиц сыра
	var cheese_dirty: bool = false
	var i_c: int = cheese_particles.size() - 1
	while i_c >= 0:
		var cp: Dictionary = cheese_particles[i_c]
		cp["life"] -= delta
		if cp["life"] <= 0.0:
			cheese_particles.remove_at(i_c)
		else:
			cp["pos"] += cp["vel"] * delta
			cp["alpha"] = clampf(cp["life"] / 0.45, 0.0, 1.0)
		cheese_dirty = true
		i_c -= 1

	# Пар над горячей пиццей из печи
	var p_hot: PizzaData = GameManager.current_pizza if GameManager else null
	if p_hot and p_hot.is_baked and (current_stage == PizzaStage.ON_CUTTING_BOARD or current_stage == PizzaStage.IN_BOX):
		if randf() < 0.22:
			var center_hot: Vector2 = CUTTING_BOARD_CENTER if current_stage == PizzaStage.ON_CUTTING_BOARD else (BOX_RECT.position + BOX_RECT.size * 0.5)
			var offset_x: float = randf_range(-65.0, 65.0)
			var offset_y: float = randf_range(-30.0, 40.0)
			steam_particles.append({
				"pos": center_hot + Vector2(offset_x, offset_y),
				"vel": Vector2(randf_range(-8.0, 8.0), randf_range(-35.0, -55.0)),
				"size": randf_range(8.0, 14.0),
				"alpha": 0.55,
				"life": randf_range(0.8, 1.3),
				"max_life": 1.2
			})

	# Обновление частиц пара
	var steam_dirty: bool = false
	var i_s: int = steam_particles.size() - 1
	while i_s >= 0:
		var sp: Dictionary = steam_particles[i_s]
		sp["life"] -= delta
		if sp["life"] <= 0.0:
			steam_particles.remove_at(i_s)
		else:
			sp["pos"] += sp["vel"] * delta
			sp["size"] += delta * 12.0
			sp["alpha"] = clampf(sp["life"] / sp["max_life"], 0.0, 1.0) * 0.45
		steam_dirty = true
		i_s -= 1

	if cheese_dirty or steam_dirty:
		queue_redraw()

	# Анимация выпекания в печи
	if current_stage == PizzaStage.IN_OVEN:
		var speed_mult: float = 2.0 if is_fast_forward else 1.0
		if GameManager and GameManager.is_upgraded("upgrade_fast_oven"):
			speed_mult *= 1.8

		oven_progress += delta * oven_speed * speed_mult
		oven_timer += delta

		if GameManager and GameManager.current_pizza:
			# Запекание пиццы
			GameManager.current_pizza.bake_level = minf(1.0, GameManager.current_pizza.bake_level + delta * 0.18 * speed_mult)
			if GameManager.current_pizza.bake_level >= 0.45:
				GameManager.current_pizza.is_baked = true

		if oven_progress >= 1.0:
			# Пицца вышла из печи и переместилась на стол нарезки!
			current_stage = PizzaStage.ON_CUTTING_BOARD
			oven_progress = 0.0
			is_fast_forward = false
			oven_ready_banner_timer = 2.5
			if GameManager and GameManager.current_pizza:
				GameManager.current_pizza.bake_stage = mini(3, GameManager.current_pizza.bake_stage + 1)
			if GameManager and GameManager.is_tutorial_active and GameManager.tutorial_step == 4:
				GameManager.set_tutorial_step(5)

		queue_redraw()

	var m_pos: Vector2 = get_local_mouse_position()
	_update_hover(m_pos)


func _update_hover(pos: Vector2) -> void:
	var old_hover: String = hovered_btn
	hovered_btn = ""

	if btn_to_oven_rect.has_point(pos) and _can_send_to_oven():
		hovered_btn = "to_oven"
	elif btn_rebake_rect.has_point(pos) and _can_rebake_in_oven():
		hovered_btn = "rebake"
	elif btn_to_box_rect.has_point(pos) and _can_put_in_box():
		hovered_btn = "to_box"
	elif btn_close_box_rect.has_point(pos) and _can_close_box():
		hovered_btn = "close_box"
	elif btn_serve_rect.has_point(pos) and _can_serve():
		hovered_btn = "serve"
	elif btn_fast_forward_rect.has_point(pos) and current_stage == PizzaStage.IN_OVEN:
		hovered_btn = "fast_forward"
	elif TRASH_RECT.has_point(pos) and _has_pizza_on_table():
		hovered_btn = "trash"

	if old_hover != hovered_btn:
		queue_redraw()


func _draw() -> void:
	# 1. Задний фон кухни (пастельная шашечка)
	_draw_kitchen_background()

	# 2. Верхняя полка с лотками ингредиентов
	_draw_ingredient_trays()

	# 3. Разделочный стол сборки (слева)
	_draw_prep_station()

	# 4. Стол нарезки и коробка (справа)
	_draw_cutting_and_box_station()

	# 5. Задняя часть конвейерной печи (решетки, задняя стенка и нагревательные спирали)
	_draw_conveyor_oven_back()

	# 6. Отрисовка активной пиццы (внутри печи она лежит прямо на конвейерной ленте)
	_draw_active_pizza()

	# 6.1. Отрисовка частиц: сырные крошки и пар над пиццей
	_draw_kitchen_particles()

	# 7. Передний корпус конвейерной печи (фасад, крыша, окошко с рамой, прикрывающее пиццу сверху, и панель управления)
	_draw_conveyor_oven_front()

	# 8. Кнопки управления и навигации
	_draw_ui_buttons()

	# 9. Верхняя панель HUD кухни: время, терпение клиента и деньги
	_draw_kitchen_top_hud()

	# 10. Линия резки ножом (рисуется только поверх пиццы на столе нарезки)
	if is_cutting and current_stage == PizzaStage.ON_CUTTING_BOARD:
		var p1_rel: Vector2 = cut_start_pos - CUTTING_BOARD_CENTER
		var p2_rel: Vector2 = cut_current_pos - CUTTING_BOARD_CENTER
		var clipped_cut: PackedVector2Array = PizzaData._clip_line_to_circle(p1_rel, p2_rel, 115.0)
		if clipped_cut.size() == 2:
			var start_pt: Vector2 = CUTTING_BOARD_CENTER + clipped_cut[0]
			var end_pt: Vector2 = CUTTING_BOARD_CENTER + clipped_cut[1]
			_draw_knife_cut_seam(start_pt, end_pt, true)

		# Живой круглый нож для нарезки пиццы
		_draw_pizza_cutter_tool(cut_current_pos, cut_start_pos)

	# 11. Интерактивный курсор соуса (половник), когда выбран соус
	if selected_tool == &"sauce":
		_draw_sauce_ladle_cursor(get_local_mouse_position())


## Отрисовка частиц пара и сыра
func _draw_kitchen_particles() -> void:
	# 1. Частицы пара над горячей пиццей
	for sp in steam_particles:
		var col_steam: Color = Color(0.96, 0.94, 0.92, sp["alpha"])
		draw_circle(sp["pos"], sp["size"], col_steam)

	# 2. Мелкие белые крошки сыра
	for cp in cheese_particles:
		var col_cheese: Color = Color(1.0, 0.98, 0.88, cp["alpha"])
		draw_circle(cp["pos"], 2.5, col_cheese)
		draw_circle(cp["pos"], 3.5, Color(1, 1, 1, cp["alpha"] * 0.7), false, 1.0)


## Реалистичный разрез ножом по пицце:
## Не плоская черточка, а живой физичный шов с глубиной тени, раздавленным сыром и тестом
func _draw_knife_cut_seam(p1: Vector2, p2: Vector2, is_live_draw: bool = false) -> void:
	var delta: Vector2 = p2 - p1
	var length: float = delta.length()
	if length < 2.0:
		return

	var normal: Vector2 = Vector2(-delta.y, delta.x).normalized()
	var steps: int = int(clampf(length / 7.0, 4.0, 48.0))

	# 1. Мягкая внешняя тень/углубление разрезанного теста и сыра (подложка рассеянной тени)
	draw_line(p1, p2, Color(0.38, 0.20, 0.12, 0.28), 5.5)

	# 2. Светлый отблеск натянутого/разрезанного расплавленного сыра по одной из кромок (3D глубина)
	draw_line(p1 + normal * 1.5, p2 + normal * 1.5, Color(1.0, 0.96, 0.82, 0.38), 1.6)

	# 3. Живая органичная линия глубокого прореза (микро-неровности от лезвия)
	var prev_pt: Vector2 = p1
	for i in range(1, steps + 1):
		var t: float = float(i) / float(steps)
		var base_pt: Vector2 = p1.lerp(p2, t)
		# Псевдослучайное смещение для естественной текстуры реза, завязанное на координатах
		var jitter_factor: float = sin(base_pt.x * 0.45 + base_pt.y * 0.32) * 0.75
		var curr_pt: Vector2 = base_pt + normal * jitter_factor

		# Глубокая темная щель в тесте
		draw_line(prev_pt, curr_pt, Color(0.32, 0.16, 0.08, 0.90), 2.4)
		# Внутренний глубокий контактный шов
		draw_line(prev_pt, curr_pt, Color(0.20, 0.09, 0.04, 0.95), 1.2)

		# Мелкие крупинки и микро-крошки вдоль разреза
		if i % 3 == 0:
			var crumb_side: float = 1.0 if (i % 2 == 0) else -1.0
			var crumb_pos: Vector2 = curr_pt + normal * (crumb_side * 2.2)
			draw_circle(crumb_pos, 1.0, Color(0.85, 0.68, 0.42, 0.75))

		prev_pt = curr_pt

	# Если сейчас происходит рез, рисуем искры/микро-крошки на кончике лезвия
	if is_live_draw:
		draw_circle(p2, 3.2, Color(0.96, 0.92, 0.78))
		draw_circle(p2, 1.8, Color(0.40, 0.22, 0.12))


## Отрисовка культового дискового ножа для пиццы, следующего за рукой игрока
func _draw_pizza_cutter_tool(blade_pos: Vector2, drag_from: Vector2) -> void:
	var drag_vec: Vector2 = blade_pos - drag_from
	var move_angle: float = drag_vec.angle() if drag_vec.length() > 3.0 else -PI * 0.4
	var handle_dir: Vector2 = -Vector2(cos(move_angle), sin(move_angle)).normalized()
	# Ручка отклонена назад от направления реза
	if handle_dir.y > -0.2:
		handle_dir = Vector2(0.5, -0.85).normalized()

	var wheel_radius: float = 14.0

	# 1. Тень от ножа
	draw_circle(blade_pos + Vector2(2, 4), wheel_radius, Color(0.18, 0.12, 0.10, 0.20))

	# 2. Металлический держатель (вилка)
	var fork_end: Vector2 = blade_pos + handle_dir * 18.0
	draw_line(blade_pos, fork_end, Color(0.68, 0.70, 0.76), 6.0)

	# 3. Фирменная деревянная/пастельная ручка ножа для пиццы
	var handle_end: Vector2 = fork_end + handle_dir * 32.0
	draw_line(fork_end, handle_end, Color(0.72, 0.32, 0.44), 9.0) # Малиново-бордовая ручка
	draw_circle(handle_end, 5.0, Color(0.55, 0.22, 0.32))

	# 4. Вращающийся диск лезвия
	draw_circle(blade_pos, wheel_radius, Color(0.92, 0.94, 0.98)) # Чистая блестящая сталь
	draw_circle(blade_pos, wheel_radius, Color(0.58, 0.62, 0.68), false, 2.0) # Острая фаска
	# Центральная заклепка/болт колесика
	draw_circle(blade_pos, 3.5, Color(0.45, 0.48, 0.54))
	draw_circle(blade_pos, 1.5, Color.WHITE)


## Отрисовка половника с соусом, следующего за курсором мыши
func _draw_sauce_ladle_cursor(m_pos: Vector2) -> void:
	# Длинная металлическая ручка половника
	var handle_end: Vector2 = m_pos + Vector2(36, -38)
	draw_line(m_pos + Vector2(6, -6), handle_end, Color(0.70, 0.72, 0.76), 6.0)
	draw_line(handle_end, handle_end + Vector2(10, -10), Color(0.45, 0.25, 0.15), 8.0) # Деревянный наконечник ручки

	# Чаша половника
	draw_circle(m_pos, 16.0, Color(0.78, 0.80, 0.85))
	draw_circle(m_pos, 16.0, Color(0.55, 0.58, 0.65), false, 2.5)

	# Густой томатный соус внутри половника
	draw_circle(m_pos, 12.0, Color(0.85, 0.18, 0.14))
	draw_circle(m_pos + Vector2(-3, -3), 4.0, Color(0.98, 0.45, 0.35, 0.75))

	# Если игрок зажал ЛКМ и наносит соус на тесто — рисуем струю и брызги
	if is_drawing_sauce:
		draw_line(m_pos, m_pos + Vector2(0, 14), Color(0.85, 0.18, 0.14), 5.5)
		draw_circle(m_pos + Vector2(0, 14), 6.0, Color(0.85, 0.18, 0.14))
		# Мягкая расширяющаяся волна на тесте
		var ripple_rad: float = 8.0 + 10.0 * fmod(oven_timer * 4.0, 1.0)
		draw_circle(m_pos + Vector2(0, 14), ripple_rad, Color(0.95, 0.35, 0.25, 0.35), false, 2.0)


## 1. Фон кухни: уютная пастельная розовая/кремовая плитка в шашечку со скриншотов
func _draw_kitchen_background() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0

	# Верхняя кухонная стена (нежная персиковая/розовая плитка 40x40)
	var tile_size: float = 40.0
	var wall_h: float = 230.0
	var col_tile1: Color = Color(0.98, 0.88, 0.90) # Нежно-розовый пастельный
	var col_tile2: Color = Color(0.99, 0.95, 0.95) # Светло-кремовый

	var rows: int = int(wall_h / tile_size) + 1
	var cols: int = int(sw / tile_size) + 1
	for r in range(rows):
		for c in range(cols):
			var tile_col: Color = col_tile1 if (r + c) % 2 == 0 else col_tile2
			var t_box: Rect2 = Rect2(float(c) * tile_size, float(r) * tile_size, tile_size, tile_size)
			draw_rect(t_box, tile_col)

	# Линия стыка между стеной и столешницей
	draw_line(Vector2(0, wall_h), Vector2(sw, wall_h), Color(0.88, 0.78, 0.80), 2.0)

	# Нижняя рабочая поверхность стола (нежная теплая шашечка как на фотографиях 2, 4 и 5)
	var counter_y: float = wall_h
	var counter_tile: float = 56.0
	var col_c1: Color = Color(0.97, 0.87, 0.89) # Пастельно-розовая шашка стола
	var col_c2: Color = Color(0.99, 0.96, 0.96) # Белоснежно-кремовая шашка стола

	var c_rows: int = int((sh - counter_y) / counter_tile) + 1
	var c_cols: int = int(sw / counter_tile) + 1
	for r in range(c_rows):
		for c in range(c_cols):
			var t_col: Color = col_c1 if (r + c) % 2 == 0 else col_c2
			var t_box: Rect2 = Rect2(float(c) * counter_tile, counter_y + float(r) * counter_tile, counter_tile, counter_tile)
			draw_rect(t_box, t_col)

	# Теплый разделительный бортик рабочей зоны
	draw_line(Vector2(0, counter_y), Vector2(sw, counter_y), Color(1.0, 1.0, 1.0, 0.9), 3.0)
	draw_line(Vector2(0, counter_y + 3), Vector2(sw, counter_y + 3), Color(0.85, 0.75, 0.78), 2.0)


## 2. Лотки с ингредиентами вверху со скругленными углами и мягкими тенями (как на скриншотах 2, 4, 5)
func _draw_ingredient_trays() -> void:
	var font: Font = ThemeDB.fallback_font

	# Задняя рамка/полка под лотки со скругленными краями
	var shelf_rect: Rect2 = Rect2(70, 68, 1140, 148)
	var shelf_style: StyleBoxFlat = StyleBoxFlat.new()
	shelf_style.bg_color = Color(0.92, 0.88, 0.90)
	shelf_style.border_color = Color(0.65, 0.55, 0.58)
	shelf_style.set_border_width_all(3)
	shelf_style.set_corner_radius_all(16)
	draw_style_box(shelf_style, shelf_rect)

	for t_name: StringName in tray_rects.keys():
		var box: Rect2 = tray_rects[t_name]
		var is_sel: bool = (selected_tool == t_name)
		var is_unlocked: bool = GameManager and GameManager.is_ingredient_unlocked(t_name)

		# Тень лотка
		var tray_shadow: StyleBoxFlat = StyleBoxFlat.new()
		tray_shadow.bg_color = Color(0, 0, 0, 0.08)
		tray_shadow.set_corner_radius_all(14)
		draw_style_box(tray_shadow, Rect2(box.position + Vector2(2, 4), box.size))

		# Основной лоток со скруглением
		var tray_style: StyleBoxFlat = StyleBoxFlat.new()
		tray_style.bg_color = Color(0.99, 0.98, 0.96) if is_unlocked else Color(0.68, 0.66, 0.68)
		tray_style.border_color = Color(1.0, 0.72, 0.28) if is_sel else Color(0.60, 0.64, 0.72)
		tray_style.set_border_width_all(4 if is_sel else 3)
		tray_style.set_corner_radius_all(14)
		draw_style_box(tray_style, box)

		# Внутреннее углубление лотка (контейнер со скругленными углами)
		var inner_rect: Rect2 = Rect2(box.position.x + 5, box.position.y + 6, box.size.x - 10, box.size.y - 32)
		var inner_style: StyleBoxFlat = StyleBoxFlat.new()
		inner_style.bg_color = Color(0.93, 0.94, 0.97) if is_unlocked else Color(0.55, 0.54, 0.55)
		inner_style.border_color = Color(0.75, 0.78, 0.84) if is_unlocked else Color(0.48, 0.46, 0.48)
		inner_style.set_border_width_all(2)
		inner_style.set_corner_radius_all(10)
		draw_style_box(inner_style, inner_rect)

		if not is_unlocked:
			# Замок на заблокированных ингредиентах
			draw_string(font, Vector2(box.position.x, box.position.y + 55), "🔒", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 26, Color.WHITE)
			draw_string(font, Vector2(box.position.x, box.position.y + 85), "В магазине", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 12, Color(0.9, 0.9, 0.9))
			continue

		# Отрисовка конкретного ингредиента
		_draw_tray_contents(t_name, box)


func _draw_tray_contents(type: StringName, box: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	var cx: float = box.position.x + box.size.x * 0.5
	var cy: float = box.position.y + box.size.y * 0.45

	match type:
		&"dough_white":
			# Белое обычное тесто
			var count: int = GameManager.dough_white_count if GameManager else 6
			# Шарики теста
			for i in range(min(count, 4)):
				var offset: Vector2 = Vector2(-15 + float(i % 2) * 30, -10 + float(i / 2) * 25)
				draw_circle(Vector2(cx, cy) + offset, 14.0, Color(0.96, 0.92, 0.85))
				draw_circle(Vector2(cx, cy) + offset, 14.0, Color(0.85, 0.78, 0.68), false, 1.5)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Обычное (x%d)" % count, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"dough_wheat":
			# Пшеничное темное тесто
			var count: int = GameManager.dough_wheat_count if GameManager else 6
			for i in range(min(count, 4)):
				var offset: Vector2 = Vector2(-15 + float(i % 2) * 30, -10 + float(i / 2) * 25)
				draw_circle(Vector2(cx, cy) + offset, 14.0, Color(0.76, 0.62, 0.48))
				draw_circle(Vector2(cx, cy) + offset, 14.0, Color(0.58, 0.45, 0.32), false, 1.5)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Пшеничное (x%d)" % count, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"sauce":
			# Красный соус с половником
			draw_circle(Vector2(cx, cy), 28.0, Color(0.88, 0.18, 0.15))
			draw_circle(Vector2(cx, cy), 28.0, Color(0.68, 0.12, 0.10), false, 2.0)
			# Ручка половника
			draw_line(Vector2(cx, cy), Vector2(cx + 25, cy - 25), Color(0.85, 0.85, 0.9), 4.0)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Соус", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"cheese":
			# Сыр моцарелла
			draw_circle(Vector2(cx, cy), 28.0, Color(1.0, 0.94, 0.65))
			for i in range(8):
				var ang: float = float(i) * 0.8
				var p: Vector2 = Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * 14.0
				draw_line(p - Vector2(4, 0), p + Vector2(4, 0), Color(0.95, 0.82, 0.3), 3.0)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Сыр", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"sausage":
			# Колбаса / Пепперони
			for i in range(4):
				var offset: Vector2 = Vector2(-14 + float(i % 2) * 28, -10 + float(i / 2) * 22)
				draw_circle(Vector2(cx, cy) + offset, 11.0, Color(0.85, 0.22, 0.18))
				draw_circle(Vector2(cx, cy) + offset, 11.0, Color(0.65, 0.15, 0.12), false, 1.5)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Пепперони", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"mushroom":
			# Шампиньоны
			for i in range(3):
				var offset: Vector2 = Vector2(-12 + float(i) * 12, -8 + float(i % 2) * 16)
				draw_circle(Vector2(cx, cy) + offset, 9.0, Color(0.85, 0.80, 0.72))
				draw_rect(Rect2(cx + offset.x - 3, cy + offset.y + 4, 6, 8), Color(0.72, 0.68, 0.60))
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Грибы", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"olive":
			# Оливки
			for i in range(4):
				var offset: Vector2 = Vector2(-12 + float(i % 2) * 24, -8 + float(i / 2) * 18)
				draw_circle(Vector2(cx, cy) + offset, 8.0, Color(0.18, 0.18, 0.22))
				draw_circle(Vector2(cx, cy) + offset, 3.5, Color(0.88, 0.82, 0.72))
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Оливки", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"onion":
			# Лук
			draw_arc(Vector2(cx, cy), 18.0, 0.0, TAU, 16, Color(0.88, 0.45, 0.78), 3.0)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Лук", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"pepper":
			# Перец
			draw_arc(Vector2(cx, cy), 16.0, 0.2, PI * 1.2, 12, Color(0.25, 0.72, 0.32), 4.0)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Перец", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))

		&"bacon":
			# Бекон
			draw_rect(Rect2(cx - 20, cy - 8, 40, 16), Color(0.68, 0.20, 0.20))
			draw_line(Vector2(cx - 20, cy), Vector2(cx + 20, cy), Color(0.95, 0.80, 0.75), 3.0)
			draw_string(font, Vector2(box.position.x, box.position.y + 110), "Бекон", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.2, 0.15, 0.1))


## Отрисовка культовой деревянной лопатки для пиццы со скругленными углами (как на скриншотах 1 и 2)
func _draw_pizza_wooden_peel(center: Vector2, peel_size: float) -> void:
	# 1. Пунктирная разметка на столе (dashed outline guide вокруг лопатки)
	var guide_rect: Rect2 = Rect2(center.x - peel_size * 0.54, center.y - peel_size * 0.54, peel_size * 1.08, peel_size * 1.08)
	var guide_style: StyleBoxFlat = StyleBoxFlat.new()
	guide_style.bg_color = Color(1.0, 1.0, 1.0, 0.35)
	guide_style.border_color = Color(0.65, 0.55, 0.55, 0.5)
	guide_style.set_border_width_all(2)
	guide_style.set_corner_radius_all(38)
	draw_style_box(guide_style, guide_rect)

	# 2. Мягкая тень под лопаткой
	var shadow_rect: Rect2 = Rect2(center.x - peel_size * 0.5 + 4, center.y - peel_size * 0.5 + 8, peel_size, peel_size)
	var shadow_style: StyleBoxFlat = StyleBoxFlat.new()
	shadow_style.bg_color = Color(0, 0, 0, 0.12)
	shadow_style.set_corner_radius_all(34)
	draw_style_box(shadow_style, shadow_rect)

	# 3. Основной корпус деревянной доски: округлый квадрат (warm honey wood)
	var peel_rect: Rect2 = Rect2(center.x - peel_size * 0.5, center.y - peel_size * 0.5, peel_size, peel_size)
	var peel_style: StyleBoxFlat = StyleBoxFlat.new()
	peel_style.bg_color = Color(0.79, 0.58, 0.42) # Теплый имбирно-древесный оттенок
	peel_style.border_color = Color(0.46, 0.30, 0.20) # Темная контурная обводка
	peel_style.set_border_width_all(4)
	peel_style.set_corner_radius_all(34)
	draw_style_box(peel_style, peel_rect)

	# 4. Ручка лопатки снизу с плавным переходом и отверстием
	var handle_w: float = 46.0
	var handle_h: float = 68.0
	var handle_x: float = center.x - handle_w * 0.5
	var handle_y: float = center.y + peel_size * 0.5 - 6.0

	var handle_style: StyleBoxFlat = StyleBoxFlat.new()
	handle_style.bg_color = Color(0.79, 0.58, 0.42)
	handle_style.border_color = Color(0.46, 0.30, 0.20)
	handle_style.set_border_width_all(4)
	handle_style.corner_radius_bottom_left = 22
	handle_style.corner_radius_bottom_right = 22
	handle_style.corner_radius_top_left = 12
	handle_style.corner_radius_top_right = 12
	draw_style_box(handle_style, Rect2(handle_x, handle_y, handle_w, handle_h))

	# Отверстие для подвешивания лопатки
	var hole_pos: Vector2 = Vector2(center.x, handle_y + handle_h - 18)
	draw_circle(hole_pos, 8.0, Color(0.46, 0.30, 0.20))
	draw_circle(hole_pos, 5.0, Color(0.97, 0.87, 0.89)) # Виден пол стола внутри отверстия

	# Текстурные крапинки древесины
	var speckle_col: Color = Color(0.46, 0.30, 0.20, 0.45)
	draw_circle(center + Vector2(-peel_size * 0.38, -peel_size * 0.32), 2.5, speckle_col)
	draw_circle(center + Vector2(peel_size * 0.36, -peel_size * 0.25), 2.0, speckle_col)
	draw_circle(center + Vector2(peel_size * 0.35, peel_size * 0.28), 2.2, speckle_col)
	draw_circle(center + Vector2(-peel_size * 0.36, peel_size * 0.34), 2.0, speckle_col)
	draw_circle(Vector2(center.x + 6, handle_y + 20), 1.8, speckle_col)


## 3. Разделочный стол сборки пиццы (деревянная лопатка со скриншота 1 и 2)
func _draw_prep_station() -> void:
	var center: Vector2 = PREP_BOARD_CENTER
	var peel_size: float = 270.0

	_draw_pizza_wooden_peel(center, peel_size)

	# Когда на доске НЕТ теста: показываем только аккуратную пунктирную направляющую
	var p: PizzaData = GameManager.current_pizza if GameManager else null
	if p == null or not p.has_dough:
		var font: Font = ThemeDB.fallback_font
		# Тонкий пунктирный круг границы будущей пиццы
		draw_arc(center, 115.0, 0.0, TAU, 36, Color(0.48, 0.32, 0.18, 0.35), 2.5)
		draw_string(font, Vector2(center.x - 130, center.y - 10), "Доска свободна", HORIZONTAL_ALIGNMENT_CENTER, 260, 16, Color(0.45, 0.30, 0.18))
		draw_string(font, Vector2(center.x - 140, center.y + 14), "Нажмите на шарик теста вверху", HORIZONTAL_ALIGNMENT_CENTER, 280, 13, Color(0.55, 0.38, 0.24))


## 4.1. Задняя часть конвейерной печи (решетки конвейера и внутренняя топка)
func _draw_conveyor_oven_back() -> void:
	# Металлические направляющие решетки конвейера слева и справа
	var conv_rect: Rect2 = Rect2(OVEN_RECT.position.x, OVEN_RECT.position.y + 35, OVEN_RECT.size.x, 160)
	var conv_style: StyleBoxFlat = StyleBoxFlat.new()
	conv_style.bg_color = Color(0.38, 0.40, 0.46)
	conv_style.border_color = Color(0.24, 0.26, 0.30)
	conv_style.set_border_width_all(3)
	conv_style.set_corner_radius_all(14)
	draw_style_box(conv_style, conv_rect)

	# Стержни конвейерной ленты
	for x in range(int(OVEN_RECT.position.x + 8), int(OVEN_RECT.position.x + OVEN_RECT.size.x - 8), 16):
		draw_line(Vector2(float(x), OVEN_RECT.position.y + 40), Vector2(float(x), OVEN_RECT.position.y + 190), Color(0.68, 0.72, 0.78), 4.0)

	# Внутренняя темная камера печи (задний фон за пиццей)
	var chamber_bg: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x + 8, OVEN_CHAMBER_RECT.position.y + 40, OVEN_CHAMBER_RECT.size.x - 16, 150)
	draw_rect(chamber_bg, Color(0.12, 0.08, 0.06))

	# Задние нагревательные спирали
	var glow_col: Color = Color(1.0, 0.45, 0.10, 0.85 + 0.15 * sin(oven_timer * 8.0))
	for y in range(int(chamber_bg.position.y + 15), int(chamber_bg.position.y + 140), 24):
		draw_line(Vector2(chamber_bg.position.x + 10, float(y)), Vector2(chamber_bg.position.x + chamber_bg.size.x - 10, float(y)), glow_col, 5.0)


## 4.2. Передний фасад печи (рисуется ПОВЕРХ пиццы, создавая реалистичное нахождение пиццы ВНУТРИ духовки)
func _draw_conveyor_oven_front() -> void:
	var font: Font = ThemeDB.fallback_font

	# Тень корпуса печи
	var oven_shadow: StyleBoxFlat = StyleBoxFlat.new()
	oven_shadow.bg_color = Color(0, 0, 0, 0.12)
	oven_shadow.set_corner_radius_all(22)
	draw_style_box(oven_shadow, Rect2(OVEN_CHAMBER_RECT.position + Vector2(3, 6), OVEN_CHAMBER_RECT.size))

	# Верхняя часть корпуса печи (над входом в топку)
	var top_hood_rect: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x, OVEN_CHAMBER_RECT.position.y, OVEN_CHAMBER_RECT.size.x, 56)
	var top_hood_style: StyleBoxFlat = StyleBoxFlat.new()
	top_hood_style.bg_color = Color(0.82, 0.85, 0.90)
	top_hood_style.border_color = Color(0.42, 0.45, 0.52)
	top_hood_style.set_border_width_all(4)
	top_hood_style.corner_radius_top_left = 22
	top_hood_style.corner_radius_top_right = 22
	draw_style_box(top_hood_style, top_hood_rect)

	# Нижняя часть корпуса печи (под входом в топку)
	var btm_hood_rect: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x, OVEN_CHAMBER_RECT.position.y + OVEN_CHAMBER_RECT.size.y - 56, OVEN_CHAMBER_RECT.size.x, 56)
	var btm_hood_style: StyleBoxFlat = StyleBoxFlat.new()
	btm_hood_style.bg_color = Color(0.82, 0.85, 0.90)
	btm_hood_style.border_color = Color(0.42, 0.45, 0.52)
	btm_hood_style.set_border_width_all(4)
	btm_hood_style.corner_radius_bottom_left = 22
	btm_hood_style.corner_radius_bottom_right = 22
	draw_style_box(btm_hood_style, btm_hood_rect)

	# Боковые колонны печи
	var left_col_rect: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x, OVEN_CHAMBER_RECT.position.y + 50, 18, OVEN_CHAMBER_RECT.size.y - 100)
	var right_col_rect: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x + OVEN_CHAMBER_RECT.size.x - 18, OVEN_CHAMBER_RECT.position.y + 50, 18, OVEN_CHAMBER_RECT.size.y - 100)
	draw_rect(left_col_rect, Color(0.78, 0.81, 0.86))
	draw_rect(left_col_rect, Color(0.42, 0.45, 0.52), false, 3.0)
	draw_rect(right_col_rect, Color(0.78, 0.81, 0.86))
	draw_rect(right_col_rect, Color(0.42, 0.45, 0.52), false, 3.0)

	# Тонированное смотровое стекло печи (полупрозрачное темное стекло с вертикальными металлическими прутьями со скриншота 3)
	var glass_rect: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x + 18, OVEN_CHAMBER_RECT.position.y + 52, OVEN_CHAMBER_RECT.size.x - 36, 134)
	draw_rect(glass_rect, Color(0.12, 0.12, 0.16, 0.45)) # Полупрозрачное затемнение
	# Решетка на стекле смотрового окна
	for x in range(int(glass_rect.position.x + 10), int(glass_rect.position.x + glass_rect.size.x - 8), 16):
		draw_line(Vector2(float(x), glass_rect.position.y), Vector2(float(x), glass_rect.position.y + glass_rect.size.y), Color(0.55, 0.58, 0.65, 0.6), 3.0)

	# Рамка окна
	var frame_style: StyleBoxFlat = StyleBoxFlat.new()
	frame_style.bg_color = Color(0, 0, 0, 0.0)
	frame_style.border_color = Color(0.40, 0.42, 0.48)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(10)
	draw_style_box(frame_style, glass_rect)

	# Верхнее табло температуры со шкалой и сердечками (со скриншота 3!)
	var gauge_rect: Rect2 = Rect2(OVEN_CHAMBER_RECT.position.x + 22, OVEN_CHAMBER_RECT.position.y + 14, 196, 28)
	var gauge_style: StyleBoxFlat = StyleBoxFlat.new()
	gauge_style.bg_color = Color(0.18, 0.20, 0.24)
	gauge_style.border_color = Color(0.35, 0.38, 0.44)
	gauge_style.set_border_width_all(2)
	gauge_style.set_corner_radius_all(12)
	draw_style_box(gauge_style, gauge_rect)

	# Зеленая шкала нагрева
	var heat_pulse: float = 0.8 + 0.2 * sin(oven_timer * 6.0)
	var bar_rect: Rect2 = Rect2(gauge_rect.position.x + 28, gauge_rect.position.y + 5, 140.0 * heat_pulse, 18)
	var bar_style: StyleBoxFlat = StyleBoxFlat.new()
	bar_style.bg_color = Color(0.40, 0.88, 0.40)
	bar_style.set_corner_radius_all(6)
	draw_style_box(bar_style, bar_rect)

	# Сердечки по краям шкалы
	draw_string(font, Vector2(gauge_rect.position.x + 5, gauge_rect.position.y + 21), "❤️", HORIZONTAL_ALIGNMENT_LEFT, 20, 16, Color.RED)
	draw_string(font, Vector2(gauge_rect.position.x + 172, gauge_rect.position.y + 21), "❤️", HORIZONTAL_ALIGNMENT_LEFT, 20, 16, Color.RED)

	# Нижняя округлая кнопка ускорения выпечки ⏩ (со скриншота 3!)
	var ff_col: Color = Color(0.28, 0.75, 0.35) if not is_fast_forward else Color(1.0, 0.85, 0.2)
	if hovered_btn == "fast_forward":
		ff_col = ff_col.lightened(0.18)
	var ff_style: StyleBoxFlat = StyleBoxFlat.new()
	ff_style.bg_color = ff_col
	ff_style.border_color = Color.WHITE
	ff_style.set_border_width_all(2)
	ff_style.set_corner_radius_all(12)
	draw_style_box(ff_style, btn_fast_forward_rect)
	draw_string(font, Vector2(btn_fast_forward_rect.position.x, btn_fast_forward_rect.position.y + 24), "⏩ Ускорить", HORIZONTAL_ALIGNMENT_CENTER, btn_fast_forward_rect.size.x, 13, Color.WHITE)


## 5. Стол нарезки, коробка и мусорка (округлая доска и стиль со скриншота 4)
func _draw_cutting_and_box_station() -> void:
	var font: Font = ThemeDB.fallback_font

	# Округлая деревянная доска нарезки со скриншота 4
	_draw_pizza_wooden_peel(CUTTING_BOARD_CENTER, 260.0)

	# Направляющие нарезки пунктиром (если куплены в магазине ИЛИ во время обучения)
	var show_guides: bool = (GameManager and (GameManager.is_upgraded("upgrade_cutter_guide") or GameManager.is_tutorial_active))
	if show_guides and current_stage == PizzaStage.ON_CUTTING_BOARD:
		for i in range(3):
			var ang: float = float(i) * (PI / 3.0)
			var p1: Vector2 = CUTTING_BOARD_CENTER + Vector2(cos(ang), sin(ang)) * 115.0
			var p2: Vector2 = CUTTING_BOARD_CENTER - Vector2(cos(ang), sin(ang)) * 115.0
			draw_line(p1, p2, Color(0.9, 0.2, 0.2, 0.65), 2.5)

	# Нож-колесико для пиццы с округлой фиолетовой ручкой (со скриншота 4)
	var knife_pos: Vector2 = CUTTING_BOARD_CENTER + Vector2(-120, -110)
	draw_circle(knife_pos + Vector2(18, 0), 16.0, Color(0.88, 0.90, 0.94))
	draw_circle(knife_pos + Vector2(18, 0), 16.0, Color(0.55, 0.58, 0.62), false, 2.5)
	# Округлая фиолетовая ручка
	var knife_handle: StyleBoxFlat = StyleBoxFlat.new()
	knife_handle.bg_color = Color(0.68, 0.25, 0.40)
	knife_handle.set_corner_radius_all(10)
	draw_style_box(knife_handle, Rect2(knife_pos.x - 30, knife_pos.y - 25, 32, 14))

	# Коробка для пиццы со скругленными углами (со скриншота 4)
	var has_pink_box: bool = (GameManager and GameManager.is_upgraded("decor_pink_box"))
	var box_base_col: Color = Color(0.96, 0.72, 0.80) if has_pink_box else Color(0.68, 0.42, 0.32)
	var box_border_col: Color = Color(0.78, 0.45, 0.55) if has_pink_box else Color(0.46, 0.28, 0.20)

	var box_style: StyleBoxFlat = StyleBoxFlat.new()
	box_style.bg_color = box_base_col
	box_style.border_color = box_border_col
	box_style.set_border_width_all(3)
	box_style.set_corner_radius_all(14)
	draw_style_box(box_style, BOX_RECT)

	var p: PizzaData = GameManager.current_pizza if GameManager else null
	if p and p.in_box:
		if p.box_closed:
			# Крышка коробки закрыта
			var closed_style: StyleBoxFlat = StyleBoxFlat.new()
			closed_style.bg_color = (box_base_col.lightened(0.12))
			closed_style.border_color = box_border_col
			closed_style.set_border_width_all(3)
			closed_style.set_corner_radius_all(14)
			draw_style_box(closed_style, BOX_RECT)

			# Круглый логотип на крышке
			var emblem_col: Color = Color(0.92, 0.35, 0.50) if has_pink_box else Color(0.88, 0.22, 0.22)
			draw_circle(BOX_RECT.position + BOX_RECT.size * 0.5, 32.0, emblem_col)
			draw_circle(BOX_RECT.position + BOX_RECT.size * 0.5, 32.0, Color(1.0, 0.85, 0.3), false, 2.0)
			draw_string(font, Vector2(BOX_RECT.position.x, BOX_RECT.position.y + 82), "PIZZA", HORIZONTAL_ALIGNMENT_CENTER, BOX_RECT.size.x, 16, Color.WHITE)
		else:
			# Открытая крышка сзади
			var lid_rect: Rect2 = Rect2(BOX_RECT.position.x, BOX_RECT.position.y - 68, BOX_RECT.size.x, 68)
			var lid_style: StyleBoxFlat = StyleBoxFlat.new()
			lid_style.bg_color = (box_base_col.darkened(0.15))
			lid_style.border_color = box_border_col
			lid_style.set_border_width_all(2)
			lid_style.corner_radius_top_left = 12
			lid_style.corner_radius_top_right = 12
			draw_style_box(lid_style, lid_rect)

	# Мусорное ведро со скругленными краями (со скриншота 4)
	var trash_style: StyleBoxFlat = StyleBoxFlat.new()
	trash_style.bg_color = Color(0.58, 0.60, 0.68)
	trash_style.border_color = Color(0.38, 0.40, 0.46)
	trash_style.set_border_width_all(2)
	trash_style.set_corner_radius_all(12)
	draw_style_box(trash_style, TRASH_RECT)
	draw_circle(TRASH_RECT.position + Vector2(30, 40), 16.0, Color(0.48, 0.50, 0.58))
	draw_string(font, Vector2(TRASH_RECT.position.x, TRASH_RECT.position.y + 48), "🗑️", HORIZONTAL_ALIGNMENT_CENTER, TRASH_RECT.size.x, 18, Color.WHITE)


## 6. Отрисовка активной пиццы
func _draw_active_pizza() -> void:
	var p: PizzaData = GameManager.current_pizza if GameManager else null
	if p == null or not p.has_dough:
		return

	var center: Vector2 = PREP_BOARD_CENTER
	var rad: float = 120.0

	match current_stage:
		PizzaStage.ON_PREP_BOARD:
			center = PREP_BOARD_CENTER
			rad = lerpf(35.0, 120.0, dough_anim_progress)
		PizzaStage.IN_OVEN:
			# Движение слева направо через печь
			var oven_start_x: float = OVEN_RECT.position.x + 60.0
			var oven_end_x: float = OVEN_RECT.position.x + OVEN_RECT.size.x - 60.0
			center = Vector2(lerpf(oven_start_x, oven_end_x, oven_progress), OVEN_RECT.position.y + 120.0)
			rad = 105.0
		PizzaStage.ON_CUTTING_BOARD:
			center = CUTTING_BOARD_CENTER
			rad = 115.0
		PizzaStage.IN_BOX:
			center = BOX_RECT.position + BOX_RECT.size * 0.5
			rad = 60.0
			if p.box_closed:
				# Пицца внутри закрытой коробки, не видна
				return

	_draw_pizza_crust_and_toppings(p, center, rad)


func _draw_pizza_crust_and_toppings(p: PizzaData, center: Vector2, rad: float) -> void:
	# 1. Цвет основы теста в зависимости от типа и прожарки (со скриншотов 1 и 2)
	var bake: float = p.bake_level
	var is_wheat: bool = (p.dough_type == &"wheat")

	var crust_raw: Color = Color(0.82, 0.72, 0.58) if is_wheat else Color(0.97, 0.93, 0.86) # Светлое нежное тесто
	var crust_baked: Color = Color(0.62, 0.44, 0.28) if is_wheat else Color(0.88, 0.70, 0.46) # Золотистая румяная корочка
	var final_crust: Color = crust_raw.lerp(crust_baked, clampf(bake * 1.3, 0.0, 1.0))
	var outline_col: Color = final_crust.darkened(0.28)

	# Мягкая внешняя тень пиццы на лопатке
	draw_circle(center + Vector2(2, 4), rad + 1.0, Color(0, 0, 0, 0.12))

	# Корочка пиццы (мягкий уютный контур)
	draw_circle(center, rad, final_crust)
	draw_circle(center, rad, outline_col, false, 3.5)

	# Светлый внутренний ободок пышного теста (борт пиццы со скриншота 1 и 2)
	draw_circle(center, rad - 6.0, final_crust.lightened(0.08))

	# 2. Соус (нежный, ровный, аппетитный слой соуса в стиле Good Pizza, Great Pizza БЕЗ лишних кругов)
	if p.has_sauce or not p.sauce_points.is_empty():
		var sauce_base: Color = Color(0.86, 0.24, 0.18).lerp(Color(0.60, 0.16, 0.12), bake * 0.55)

		if p.has_sauce:
			# Чистый сплошной слой соуса, оставляющий красивый бортик
			var sauce_rad: float = rad - 16.0
			draw_circle(center, sauce_rad, sauce_base)
		else:
			# Нанесение соуса непрерывными сочными мазками
			var pts: PackedVector2Array = p.sauce_points
			var stroke_rad: float = 24.0 * (rad / 120.0)
			for i in range(pts.size()):
				var p_curr: Vector2 = center + pts[i] * (rad / 120.0)
				draw_circle(p_curr, stroke_rad, sauce_base)
				if i > 0:
					var p_prev: Vector2 = center + pts[i - 1] * (rad / 120.0)
					draw_line(p_prev, p_curr, sauce_base, stroke_rad * 2.0)

	# 3. Сыр (чистый аппетитный сливочный слой моцареллы БЕЗ раздражающих концентрических кругов)
	if p.has_cheese or not p.cheese_points.is_empty():
		var cheese_base: Color = Color(0.98, 0.92, 0.68).lerp(Color(0.88, 0.74, 0.42), bake * 0.7)

		if p.has_cheese:
			var cheese_rad: float = rad - 20.0
			draw_circle(center, cheese_rad, cheese_base)
		else:
			for pt: Vector2 in p.cheese_points:
				var c_pos: Vector2 = center + pt * (rad / 120.0)
				draw_circle(c_pos, 18.0, cheese_base)

	# 4. Начинки (милые округлые формы, сердечки и аппетитные грибочки со скриншотов с бумажным стикер-стилем)
	var current_time_sec: float = Time.get_ticks_msec() / 1000.0
	for item: Dictionary in p.toppings:
		var t_type: StringName = item.get("type", &"")
		var t_pos: Vector2 = center + (item.get("position", Vector2.ZERO) * (rad / 120.0))
		var age: float = current_time_sec - item.get("spawn_time", 0.0)
		_draw_topping_on_pizza(t_type, t_pos, bake, age)

	# 5. Линии нарезки ножом (живой, реалистичный шов разрезанного теста и сыра)
	for line_pts: PackedVector2Array in p.cut_lines:
		if line_pts.size() >= 2:
			# Ограничиваем концы линии строго радиусом пиццы rad
			var p1_rel: Vector2 = line_pts[0] * (rad / 120.0)
			var p2_rel: Vector2 = line_pts[1] * (rad / 120.0)
			if p1_rel.length() > rad:
				p1_rel = p1_rel.normalized() * rad
			if p2_rel.length() > rad:
				p2_rel = p2_rel.normalized() * rad

			var p1: Vector2 = center + p1_rel
			var p2: Vector2 = center + p2_rel
			_draw_knife_cut_seam(p1, p2, false)


## Отрисовка милых округлых начинок со скриншотов 1, 2, 4
## Сохраняет сочный пружинистый отскок (Squash & Stretch pop-in) при выкладывании, естественные цвета и мягкие тени
func _draw_topping_on_pizza(type: StringName, pos: Vector2, bake: float, age: float = 999.0) -> void:
	# Squash & Stretch коэффициент масштабирования при появлении
	var scale_pop: float = 1.0
	if age < 0.35:
		scale_pop = 1.0 + 0.38 * sin(age * 26.0) * exp(-age * 9.0)

	match type:
		&"sausage", &"pepperoni":
			# Милая пепперони: румяный кружочек с темной каймой и белыми крапинками со скриншота 2
			var r: float = 13.0 * scale_pop
			var col: Color = Color(0.88, 0.28, 0.22).lerp(Color(0.58, 0.16, 0.12), bake * 0.6)
			var rim: Color = Color(0.50, 0.15, 0.12).lerp(Color(0.35, 0.10, 0.08), bake * 0.6)

			# Мягкая тень под колбаской
			draw_circle(pos + Vector2(1, 2), r, Color(0, 0, 0, 0.15))
			draw_circle(pos, r, col)
			draw_circle(pos, r, rim, false, 2.5)

			# Милые белые крапинки специй и сала
			draw_circle(pos + Vector2(-4, -3) * scale_pop, 2.2 * scale_pop, Color(0.98, 0.94, 0.92))
			draw_circle(pos + Vector2(3, 4) * scale_pop, 2.0 * scale_pop, Color(0.98, 0.94, 0.92))
			draw_circle(pos + Vector2(4, -3) * scale_pop, 1.8 * scale_pop, Color(0.98, 0.94, 0.92))
			# Маленький блик
			draw_circle(pos + Vector2(-3, -2) * scale_pop, 1.0 * scale_pop, Color.WHITE)

		&"mushroom":
			# Очаровательный грибочек со скриншота 2 (округлая белая шляпка и ножка с темным контуром)
			var r_hat: float = 9.0 * scale_pop
			var col: Color = Color(0.98, 0.97, 0.95).lerp(Color(0.70, 0.62, 0.52), bake * 0.6)
			var rim: Color = Color(0.48, 0.40, 0.35).lerp(Color(0.32, 0.26, 0.22), bake * 0.6)

			# Тень под грибочком
			draw_circle(pos + Vector2(1, 0), 10.0 * scale_pop, Color(0, 0, 0, 0.12))

			# Ножка гриба со скруглением
			var stem_style: StyleBoxFlat = StyleBoxFlat.new()
			stem_style.bg_color = col
			stem_style.border_color = rim
			stem_style.set_border_width_all(2)
			stem_style.set_corner_radius_all(4)
			draw_style_box(stem_style, Rect2(pos.x - 3.5 * scale_pop, pos.y + 1 * scale_pop, 7 * scale_pop, 10 * scale_pop))

			# Округлая шляпка грибочка
			draw_circle(pos + Vector2(0, -2 * scale_pop), r_hat, col)
			draw_circle(pos + Vector2(0, -2 * scale_pop), r_hat, rim, false, 2.5)
			# Отрез шляпки снизу
			draw_line(Vector2(pos.x - 8 * scale_pop, pos.y + 3 * scale_pop), Vector2(pos.x + 8 * scale_pop, pos.y + 3 * scale_pop), rim, 2.0)

		&"olive":
			# Черная маслина: аккуратное округлое кольцо со скриншота 4
			var r: float = 9.0 * scale_pop
			var rim: Color = Color(0.18, 0.18, 0.22)
			draw_circle(pos + Vector2(1, 1), r, Color(0, 0, 0, 0.15))
			draw_circle(pos, r, rim)
			# Внутреннее отверстие оливки с видимым сыром внутри
			draw_circle(pos, 4.0 * scale_pop, Color(0.98, 0.91, 0.66).lerp(Color(0.88, 0.72, 0.38), bake * 0.7))
			# Блик на колечке
			draw_circle(pos + Vector2(-3, -3) * scale_pop, 1.8 * scale_pop, Color(0.55, 0.55, 0.62))

		&"onion":
			# Фиолетовый лук: милая округлая дуга-полукольцо со скриншота 4
			var col: Color = Color(0.78, 0.38, 0.72).lerp(Color(0.50, 0.22, 0.42), bake * 0.5)
			var r: float = 12.0 * scale_pop
			draw_arc(pos, r, 0.1, PI * 1.15, 16, col, 4.0 * scale_pop)
			draw_arc(pos, r - 2.0 * scale_pop, 0.1, PI * 1.15, 16, Color(0.95, 0.75, 0.90), 2.0 * scale_pop)

		&"pepper":
			# Зеленый перчик: округлая сочная полосочка со скриншота 4
			var col: Color = Color(0.28, 0.72, 0.32).lerp(Color(0.18, 0.48, 0.22), bake * 0.6)
			var r: float = 11.0 * scale_pop
			draw_arc(pos, r, -0.4, PI * 1.05, 16, col, 4.0 * scale_pop)
			draw_arc(pos, r, -0.4, PI * 1.05, 16, Color(0.18, 0.45, 0.20), false, 1.5 * scale_pop)

		&"bacon":
			# Румяный хрустящий бекон со скругленными краями
			var col: Color = Color(0.72, 0.25, 0.22).lerp(Color(0.45, 0.15, 0.12), bake * 0.6)
			var bw: float = 26.0 * scale_pop
			var bh: float = 12.0 * scale_pop
			var bacon_box: Rect2 = Rect2(pos.x - bw * 0.5, pos.y - bh * 0.5, bw, bh)
			var bacon_style: StyleBoxFlat = StyleBoxFlat.new()
			bacon_style.bg_color = col
			bacon_style.border_color = Color(0.42, 0.15, 0.12)
			bacon_style.set_border_width_all(2)
			bacon_style.set_corner_radius_all(6)
			draw_style_box(bacon_style, bacon_box)
			draw_line(Vector2(pos.x - 10 * scale_pop, pos.y), Vector2(pos.x + 10 * scale_pop, pos.y), Color(0.96, 0.85, 0.82), 3.0 * scale_pop)


## 8. Кнопки управления и навигации (милые округлые таблетки)
func _draw_ui_buttons() -> void:
	var font: Font = ThemeDB.fallback_font

	# Кнопка "В печь ➔"
	if _can_send_to_oven():
		var b_col: Color = Color(0.96, 0.56, 0.18) if hovered_btn != "to_oven" else Color(1.0, 0.66, 0.28)
		var btn_style: StyleBoxFlat = StyleBoxFlat.new()
		btn_style.bg_color = b_col
		btn_style.border_color = Color.WHITE
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(16)
		draw_style_box(btn_style, btn_to_oven_rect)
		draw_string(font, Vector2(btn_to_oven_rect.position.x, btn_to_oven_rect.position.y + 28), "В печь ➔", HORIZONTAL_ALIGNMENT_CENTER, btn_to_oven_rect.size.x, 16, Color.WHITE)

	# Кнопка "Еще в печь ♨" (запечь второй раз для румяной корочки well-done!)
	if _can_rebake_in_oven():
		var b_col: Color = Color(0.85, 0.44, 0.18) if hovered_btn != "rebake" else Color(0.95, 0.54, 0.28)
		var rebake_style: StyleBoxFlat = StyleBoxFlat.new()
		rebake_style.bg_color = b_col
		rebake_style.border_color = Color.WHITE
		rebake_style.set_border_width_all(2)
		rebake_style.set_corner_radius_all(16)
		draw_style_box(rebake_style, btn_rebake_rect)
		draw_string(font, Vector2(btn_rebake_rect.position.x, btn_rebake_rect.position.y + 28), "Еще в печь ♨", HORIZONTAL_ALIGNMENT_CENTER, btn_rebake_rect.size.x, 14, Color.WHITE)

	# Кнопка "В коробку 📦"
	if _can_put_in_box():
		var b_col: Color = Color(0.68, 0.44, 0.30) if hovered_btn != "to_box" else Color(0.78, 0.54, 0.40)
		var btn_style: StyleBoxFlat = StyleBoxFlat.new()
		btn_style.bg_color = b_col
		btn_style.border_color = Color.WHITE
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(16)
		draw_style_box(btn_style, btn_to_box_rect)
		draw_string(font, Vector2(btn_to_box_rect.position.x, btn_to_box_rect.position.y + 28), "В коробку", HORIZONTAL_ALIGNMENT_CENTER, btn_to_box_rect.size.x, 15, Color.WHITE)

	# Кнопка "Закрыть коробку"
	if _can_close_box():
		var b_col: Color = Color(0.58, 0.36, 0.24) if hovered_btn != "close_box" else Color(0.70, 0.48, 0.32)
		var btn_style: StyleBoxFlat = StyleBoxFlat.new()
		btn_style.bg_color = b_col
		btn_style.border_color = Color.WHITE
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(16)
		draw_style_box(btn_style, btn_close_box_rect)
		draw_string(font, Vector2(btn_close_box_rect.position.x, btn_close_box_rect.position.y + 28), "Закрыть крышку", HORIZONTAL_ALIGNMENT_CENTER, btn_close_box_rect.size.x, 14, Color.WHITE)

	# Кнопка "Подать клиенту!"
	if _can_serve():
		var b_col: Color = Color(0.24, 0.72, 0.38) if hovered_btn != "serve" else Color(0.32, 0.84, 0.45)
		var btn_style: StyleBoxFlat = StyleBoxFlat.new()
		btn_style.bg_color = b_col
		btn_style.border_color = Color.WHITE
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(16)
		draw_style_box(btn_style, btn_serve_rect)
		draw_string(font, Vector2(btn_serve_rect.position.x, btn_serve_rect.position.y + 28), "Подать ➔", HORIZONTAL_ALIGNMENT_CENTER, btn_serve_rect.size.x, 16, Color.WHITE)


## 9. Верхняя плашка кухни: время, трекер настроения/терпения клиента и финансы
func _draw_kitchen_top_hud() -> void:
	var font: Font = ThemeDB.fallback_font
	var sw: float = 1280.0

	# Верхняя полупрозрачная плашка со скруглением
	var hud_rect: Rect2 = Rect2(0, 0, sw, 52)
	draw_rect(hud_rect, Color(0.12, 0.14, 0.18, 0.88))
	draw_line(Vector2(0, 52), Vector2(sw, 52), Color(0.25, 0.28, 0.35), 2.0)

	# 1. Часы и текущий день
	var day_num: int = GameManager.day if GameManager else 1
	var time_str: String = GameManager.get_formatted_time() if GameManager else "12:00 PM"
	var day_time_text: String = "☀️ ДЕНЬ: %d   %s" % [day_num, time_str]
	draw_string(font, Vector2(30, 33), day_time_text, HORIZONTAL_ALIGNMENT_LEFT, 260, 17, Color(1.0, 0.90, 0.6))

	# 2. Трекер терпения и настроения клиента (смайлик меняет эмоцию в зависимости от % терпения)
	var pat: float = GameManager.customer_patience if GameManager else 100.0
	var mood_emoji: String = "🥰" if pat > 80.0 else ("😊" if pat > 55.0 else ("😐" if pat > 30.0 else "😠"))
	var pat_str: String = "%s Настроение: %.0f%%" % [mood_emoji, pat]
	var pat_col: Color = Color(0.38, 0.88, 0.45) if pat > 55.0 else (Color(0.96, 0.78, 0.22) if pat > 30.0 else Color(0.95, 0.28, 0.25))

	# Маленькая плашка под индикатор терпения
	var pat_box: Rect2 = Rect2(310, 10, 240, 32)
	var pat_style: StyleBoxFlat = StyleBoxFlat.new()
	pat_style.bg_color = Color(0, 0, 0, 0.25)
	pat_style.border_color = pat_col.darkened(0.2)
	pat_style.set_border_width_all(2)
	pat_style.set_corner_radius_all(12)
	draw_style_box(pat_style, pat_box)

	# Прогресс-бар терпения
	var p_bar_w: float = 232.0 * clampf(pat / 100.0, 0.0, 1.0)
	if p_bar_w > 0.0:
		var p_bar_style: StyleBoxFlat = StyleBoxFlat.new()
		p_bar_style.bg_color = pat_col
		p_bar_style.set_corner_radius_all(10)
		draw_style_box(p_bar_style, Rect2(pat_box.position.x + 4, pat_box.position.y + 4, p_bar_w, pat_box.size.y - 8))

	draw_string(font, Vector2(pat_box.position.x, pat_box.position.y + 22), pat_str, HORIZONTAL_ALIGNMENT_CENTER, pat_box.size.x, 14, Color.WHITE)

	# 3. Индикатор Часа пик (если активен)
	var money_x: float = 590.0
	var hint_x: float = 870.0
	var hint_w: float = 380.0

	if GameManager and GameManager.is_rush_hour:
		var r_time: float = GameManager.rush_timer
		var r_box: Rect2 = Rect2(560, 8, 195, 36)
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
		draw_string(font, Vector2(r_box.position.x, r_box.position.y + 24), timer_str, HORIZONTAL_ALIGNMENT_CENTER, r_box.size.x, 14, Color.WHITE)

		money_x = 765.0
		hint_x = 985.0
		hint_w = 280.0

	# 4. Баланс денег и кристаллы
	var money_val: float = GameManager.money if GameManager else 100.0
	var gems_val: int = GameManager.gems if GameManager else 15
	var fin_str: String = "💵 $%.2f   💎 %d" % [money_val, gems_val]
	draw_string(font, Vector2(money_x, 33), fin_str, HORIZONTAL_ALIGNMENT_LEFT, 210, 16, Color(1.0, 0.88, 0.3))

	# 5. Текст текущего заказа (шпаргалка шеф-повара на кухне)
	if GameManager and not GameManager.current_order.is_empty():
		var r_name: String = GameManager.current_order.get("recipe_id", "")
		var hint_str: String = "📋 %s" % (GameManager.current_order.get("plain_text", r_name).substr(0, 42) + "...")
		draw_string(font, Vector2(hint_x, 33), hint_str, HORIZONTAL_ALIGNMENT_LEFT, hint_w, 13, Color(0.85, 0.88, 0.95))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pos: Vector2 = get_local_mouse_position()

		# Штриховка соуса с плавной интерполяцией между движениями мыши
		if is_drawing_sauce and current_stage == PizzaStage.ON_PREP_BOARD:
			if pos.distance_to(PREP_BOARD_CENTER) <= PREP_BOARD_RADIUS * 0.84:
				if GameManager and GameManager.current_pizza:
					_add_smooth_sauce_stroke(pos)
					queue_redraw()
		elif selected_tool == &"sauce":
			queue_redraw()

		# Штриховка сыра
		elif is_drawing_cheese and current_stage == PizzaStage.ON_PREP_BOARD:
			if pos.distance_to(PREP_BOARD_CENTER) <= PREP_BOARD_RADIUS * 0.88:
				if GameManager and GameManager.current_pizza:
					GameManager.current_pizza.add_cheese_point(pos - PREP_BOARD_CENTER)
					queue_redraw()

		# Линия нарезки
		elif is_cutting and current_stage == PizzaStage.ON_CUTTING_BOARD:
			cut_current_pos = pos
			queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = get_local_mouse_position()

		if event.pressed:
			_handle_press(pos)
		else:
			_handle_release(pos)


func _handle_press(pos: Vector2) -> void:
	# 1. Стрелка в зал
	if arrow_hall_rect.has_point(pos):
		navigate_to_hall.emit()
		get_viewport().set_input_as_handled()
		return

	# 2. Ускорение печи ⏩
	if btn_fast_forward_rect.has_point(pos) and current_stage == PizzaStage.IN_OVEN:
		is_fast_forward = true
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	# 3. Кнопка "В печь"
	if btn_to_oven_rect.has_point(pos) and _can_send_to_oven():
		current_stage = PizzaStage.IN_OVEN
		oven_progress = 0.0
		if GameManager and GameManager.is_tutorial_active and GameManager.tutorial_step == 3:
			GameManager.set_tutorial_step(4)
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	# 3.1. Кнопка "Еще в печь" со стола нарезки (запекание 2-й раз)
	if btn_rebake_rect.has_point(pos) and _can_rebake_in_oven():
		current_stage = PizzaStage.IN_OVEN
		oven_progress = 0.0
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	# 4. Кнопка "В коробку"
	if btn_to_box_rect.has_point(pos) and _can_put_in_box():
		if GameManager and GameManager.current_pizza:
			GameManager.current_pizza.in_box = true
		current_stage = PizzaStage.IN_BOX
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	# 5. Кнопка "Закрыть коробку"
	if btn_close_box_rect.has_point(pos) and _can_close_box():
		if GameManager and GameManager.current_pizza:
			GameManager.current_pizza.box_closed = true
			if GameManager.is_tutorial_active and GameManager.tutorial_step == 6:
				GameManager.set_tutorial_step(7)
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	# 6. Кнопка "Подать"
	if btn_serve_rect.has_point(pos) and _can_serve():
		navigate_to_hall.emit()
		get_viewport().set_input_as_handled()
		return

	# 7. Мусорка
	if TRASH_RECT.has_point(pos) and _has_pizza_on_table():
		_trash_pizza()
		get_viewport().set_input_as_handled()
		return

	# 8. Клик по лоткам ингредиентов вверху
	for t_name: StringName in tray_rects.keys():
		if tray_rects[t_name].has_point(pos):
			_select_tool(t_name)
			get_viewport().set_input_as_handled()
			return

	# 9. Действия на столе сборки
	if current_stage == PizzaStage.ON_PREP_BOARD and pos.distance_to(PREP_BOARD_CENTER) <= PREP_BOARD_RADIUS:
		_handle_prep_board_click(pos)
		get_viewport().set_input_as_handled()
		return

	# 10. Действия на столе нарезки
	if current_stage == PizzaStage.ON_CUTTING_BOARD and pos.distance_to(CUTTING_BOARD_CENTER) <= CUTTING_BOARD_RADIUS:
		is_cutting = true
		cut_start_pos = pos
		cut_current_pos = pos
		get_viewport().set_input_as_handled()
		return


func _handle_release(pos: Vector2) -> void:
	if is_drawing_sauce:
		var p: PizzaData = GameManager.current_pizza if GameManager else null
		if p and (p.has_sauce or p.sauce_points.size() >= 12):
			p.has_sauce = true
			if GameManager and GameManager.is_tutorial_active and GameManager.tutorial_step == 2:
				GameManager.set_tutorial_step(3)
	is_drawing_sauce = false
	last_sauce_draw_pos = Vector2.ZERO
	is_drawing_cheese = false

	# Завершение нарезки
	if is_cutting and current_stage == PizzaStage.ON_CUTTING_BOARD:
		is_cutting = false
		if cut_start_pos.distance_to(pos) >= 40.0:
			if GameManager and GameManager.current_pizza:
				var p1: Vector2 = cut_start_pos - CUTTING_BOARD_CENTER
				var p2: Vector2 = pos - CUTTING_BOARD_CENTER
				GameManager.current_pizza.add_cut(p1, p2)
				GameManager.play_sfx("knife_cut")
				if GameManager.is_tutorial_active and GameManager.tutorial_step == 5 and GameManager.current_pizza.slice_count >= 6:
					GameManager.set_tutorial_step(6)
		queue_redraw()
		get_viewport().set_input_as_handled()


func _select_tool(tool_name: StringName) -> void:
	if not GameManager or not GameManager.is_ingredient_unlocked(tool_name):
		return

	# Если это тесто, сразу кладем его на пустую доску сборки!
	if tool_name == &"dough_white" or tool_name == &"dough_wheat":
		# Если текущая пицца пустая, автоматически переключаем на стол сборки
		if GameManager and GameManager.current_pizza and not GameManager.current_pizza.has_dough:
			current_stage = PizzaStage.ON_PREP_BOARD
		if current_stage == PizzaStage.ON_PREP_BOARD:
			if GameManager.current_pizza and not GameManager.current_pizza.has_dough:
				var dough_type: StringName = &"white" if tool_name == &"dough_white" else &"wheat"
				if GameManager.use_dough(dough_type):
					GameManager.current_pizza.set_dough(dough_type)
					GameManager.play_sfx("dough_slap")
					GameManager.request_screen_shake(2.5, 0.12) # Легкая деликатная микро-тряска от шлепка теста
					selected_tool = &""
					dough_anim_progress = 0.0
					if GameManager.is_tutorial_active and GameManager.tutorial_step == 1:
						GameManager.set_tutorial_step(2)
					queue_redraw()
					return
		selected_tool = tool_name
	else:
		selected_tool = tool_name

	queue_redraw()


func _handle_prep_board_click(pos: Vector2) -> void:
	var p: PizzaData = GameManager.current_pizza if GameManager else null
	if p == null:
		return

	# Если теста нет, а выбран инструмент теста — кладем тесто
	if not p.has_dough:
		if selected_tool == &"dough_white" or selected_tool == &"dough_wheat":
			var d_type: StringName = &"white" if selected_tool == &"dough_white" else &"wheat"
			if GameManager and GameManager.use_dough(d_type):
				p.set_dough(d_type)
				GameManager.play_sfx("dough_slap")
				GameManager.request_screen_shake(2.5, 0.12)
				selected_tool = &""
				dough_anim_progress = 0.0
				queue_redraw()
		return

	# Если тесто есть:
	match selected_tool:
		&"sauce":
			is_drawing_sauce = true
			last_sauce_draw_pos = pos
			if not p.has_sauce:
				if GameManager:
					GameManager.deduct_ingredient_cost(&"sauce")
					GameManager.play_sfx("sauce_spread")
			p.add_sauce_point(pos - PREP_BOARD_CENTER)
			if GameManager and GameManager.is_tutorial_active and GameManager.tutorial_step == 2 and p.has_sauce:
				GameManager.set_tutorial_step(3)
			queue_redraw()

		&"cheese":
			is_drawing_cheese = true
			if not p.has_cheese:
				if GameManager:
					GameManager.deduct_ingredient_cost(&"cheese")
					GameManager.play_sfx("cheese_shred")
			p.add_cheese_point(pos - PREP_BOARD_CENTER)
			# Сочные частицы: вылетающие аппетитные сырные крошки
			for _k in range(5):
				cheese_particles.append({
					"pos": pos + Vector2(randf_range(-10, 10), randf_range(-10, 10)),
					"vel": Vector2(randf_range(-35.0, 35.0), randf_range(15.0, 50.0)),
					"alpha": 1.0,
					"life": randf_range(0.35, 0.55)
				})
			if GameManager and GameManager.is_tutorial_active and GameManager.tutorial_step == 3 and p.has_cheese:
				GameManager.set_tutorial_step(4)
			queue_redraw()

		&"sausage", &"mushroom", &"olive", &"onion", &"pepper", &"bacon":
			# Добавляем кусочек начинки
			if GameManager:
				GameManager.deduct_ingredient_cost(selected_tool)
				GameManager.play_sfx("knife_cut")
			p.add_topping(selected_tool, pos - PREP_BOARD_CENTER)
			queue_redraw()


func _trash_pizza() -> void:
	if GameManager:
		GameManager.current_pizza = PizzaData.new()
	current_stage = PizzaStage.ON_PREP_BOARD
	selected_tool = &""
	queue_redraw()


func _has_pizza_on_table() -> bool:
	if GameManager and GameManager.current_pizza:
		return GameManager.current_pizza.has_dough
	return false


func _can_send_to_oven() -> bool:
	return current_stage == PizzaStage.ON_PREP_BOARD and _has_pizza_on_table()


func _can_rebake_in_oven() -> bool:
	return current_stage == PizzaStage.ON_CUTTING_BOARD and _has_pizza_on_table()


func _can_put_in_box() -> bool:
	return current_stage == PizzaStage.ON_CUTTING_BOARD and _has_pizza_on_table()


func _can_close_box() -> bool:
	if current_stage == PizzaStage.IN_BOX and GameManager and GameManager.current_pizza:
		return not GameManager.current_pizza.box_closed
	return false


func _can_serve() -> bool:
	if GameManager and GameManager.current_pizza:
		return GameManager.current_pizza.in_box or GameManager.current_pizza.is_baked or current_stage == PizzaStage.ON_CUTTING_BOARD
	return false


func _on_dough_restocked(_dough_type: StringName) -> void:
	queue_redraw()


func _on_state_changed(_old_s: int, new_s: int) -> void:
	if new_s == GameManager.State.PIZZA_PREP:
		# Если предыдущая пицца была отдана или утилизирована, сбрасываем стадию на стол сборки
		if GameManager and GameManager.current_pizza and not GameManager.current_pizza.has_dough:
			current_stage = PizzaStage.ON_PREP_BOARD
			selected_tool = &""
		queue_redraw()


## Плавное непрерывное нанесение соуса на тесто с интерполяцией
func _add_smooth_sauce_stroke(pos: Vector2) -> void:
	var p: PizzaData = GameManager.current_pizza if GameManager else null
	if p == null:
		return

	if last_sauce_draw_pos == Vector2.ZERO:
		last_sauce_draw_pos = pos
		p.add_sauce_point(pos - PREP_BOARD_CENTER)
		return

	var dist: float = last_sauce_draw_pos.distance_to(pos)
	if dist >= 10.0:
		var steps: int = int(dist / 10.0)
		for s in range(1, steps + 1):
			var interp_p: Vector2 = last_sauce_draw_pos.lerp(pos, float(s) / float(steps))
			if interp_p.distance_to(PREP_BOARD_CENTER) <= PREP_BOARD_RADIUS * 0.84:
				p.add_sauce_point(interp_p - PREP_BOARD_CENTER)
		last_sauce_draw_pos = pos

		if GameManager and GameManager.is_tutorial_active and GameManager.tutorial_step == 2 and p.has_sauce:
			GameManager.set_tutorial_step(3)
