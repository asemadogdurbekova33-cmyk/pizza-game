class_name Shop
extends CanvasLayer

## Shop — Магазин ремонта зала, мебели, новых ингредиентов и оборудования (1280x720).
## Позволяет игроку тратить заработанные деньги на визуальный ремонт пиццерии и новые рецепты.

var active_tab: int = 0 # 0 = Ремонт и мебель, 1 = Ингредиенты, 2 = Оборудование

var shop_control: Control = null

# Вкладки
const TAB_NAMES: Array[String] = ["🛠️ Ремонт и мебель", "🧀 Новые ингредиенты", "⚙️ Оборудование"]
var tab_rects: Array[Rect2] = [
	Rect2(260, 95, 240, 48),
	Rect2(520, 95, 240, 48),
	Rect2(780, 95, 240, 48)
]

# Кнопки выхода
var close_button_rect: Rect2 = Rect2(1080, 25, 140, 48)
var start_day_button_rect: Rect2 = Rect2(980, 640, 240, 52)

var hovered_item_id: String = ""
var is_hover_close: bool = false
var is_hover_start_day: bool = false

# Каталог товаров
const SHOP_ITEMS: Dictionary = {
	# 0: Ремонт зала и мебель
	0: [
		{
			"id": "decor_flower_vase",
			"type": "renovation",
			"name": "Вазочка с цветами",
			"desc": "Нежная керамическая вазочка со свежими тюльпанами на прилавок пиццерии.",
			"price": 35.0,
			"icon": "💐"
		},
		{
			"id": "decor_maneki_cat",
			"type": "renovation",
			"name": "Кот-манеки (Maneki-neko)",
			"desc": "Японский котик счастья, машущий лапкой. Приманивает клиентов и дает +5% к чаевым!",
			"price": 60.0,
			"icon": "🐱"
		},
		{
			"id": "decor_cozy_wallpaper",
			"type": "renovation",
			"name": "Уютные обои зала",
			"desc": "Сменить цвет стен на нежный пастельно-сливочный с полосками.",
			"price": 45.0,
			"icon": "🎨"
		},
		{
			"id": "decor_pink_box",
			"type": "renovation",
			"name": "Розовые коробки для пиццы",
			"desc": "Эстетичные нежно-розовые коробки для упаковки пиццы вместо стандартных картонных.",
			"price": 40.0,
			"icon": "📦"
		},
		{
			"id": "renovation_brick_wall",
			"type": "renovation",
			"name": "Кирпичная кладка стен",
			"desc": "Теплые кирпичные колонны и стильная отделка стен как в настоящей итальянской пиццерии.",
			"price": 80.0,
			"icon": "🧱"
		},
		{
			"id": "renovation_checker_floor",
			"type": "renovation",
			"name": "Плитка шашечкой",
			"desc": "Классический ретро-пол в нежно-розовую и белую шашечку.",
			"price": 65.0,
			"icon": "🏁"
		},
		{
			"id": "renovation_tables",
			"type": "renovation",
			"name": "Столики со скатертями",
			"desc": "Уютные столики с красными скатертями и деревянными стульями для посетителей.",
			"price": 75.0,
			"icon": "🪑"
		},
		{
			"id": "renovation_mirror",
			"type": "renovation",
			"name": "Морская рамка на стойку",
			"desc": "Красивая декоративная рамка с ракушками и морской звездой на прилавок.",
			"price": 40.0,
			"icon": "🐚"
		},
		{
			"id": "renovation_plant",
			"type": "renovation",
			"name": "Растение в керамическом горшке",
			"desc": "Живой цветок на прилавке, добавляет уюта ресторану.",
			"price": 30.0,
			"icon": "🪴"
		},
		{
			"id": "renovation_neon",
			"type": "renovation",
			"name": "Неоновая вывеска PIZZA",
			"desc": "Яркий светящийся неоновый знак над витриной.",
			"price": 95.0,
			"icon": "✨"
		},
		{
			"id": "renovation_tip_jar",
			"type": "renovation",
			"name": "Стеклянная банка для чаевых",
			"desc": "Стильная банка с монетами на прилавке. Увеличивает чаевые на +25%!",
			"price": 50.0,
			"icon": "🫙"
		}
	],
	# 1: Новые ингредиенты
	1: [
		{
			"id": "mushroom",
			"type": "ingredient",
			"name": "Свежие шампиньоны",
			"desc": "Нарезанные лесные грибочки. Позволяет готовить грибную пиццу!",
			"price": 85.0,
			"icon": "🍄"
		},
		{
			"id": "olive",
			"type": "ingredient",
			"name": "Маслины и оливки",
			"desc": "Сочные средиземноморские оливки для новых заказов.",
			"price": 95.0,
			"icon": "🫒"
		},
		{
			"id": "onion",
			"type": "ingredient",
			"name": "Хрустящий сладкий лук",
			"desc": "Ароматные колечки лука для пикантных заказов.",
			"price": 70.0,
			"icon": "🧅"
		},
		{
			"id": "pepper",
			"type": "ingredient",
			"name": "Зеленый перец",
			"desc": "Свежие кусочки сладкого болгарского перца.",
			"price": 80.0,
			"icon": "🫑"
		},
		{
			"id": "bacon",
			"type": "ingredient",
			"name": "Хрустящий бекон",
			"desc": "Поджаристые ломтики бекона для мясных шедевров.",
			"price": 110.0,
			"icon": "🥓"
		}
	],
	# 2: Оборудование кухни
	2: [
		{
			"id": "upgrade_fast_oven",
			"type": "equipment",
			"name": "Турбо-печь (Conveyor Boost)",
			"desc": "Ускоренная конвейерная лента: пицца выпекается в 2 раза быстрее!",
			"price": 120.0,
			"icon": "⚡"
		},
		{
			"id": "upgrade_cutter_guide",
			"type": "equipment",
			"name": "Направляющие нарезки",
			"desc": "Показывает идеальные пунктирные линии на столе нарезки для точных кусков.",
			"price": 60.0,
			"icon": "🔪"
		}
	]
}


func _ready() -> void:
	visible = false
	layer = 25

	shop_control = Control.new()
	shop_control.name = "ShopControl"
	shop_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_control.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_control.draw.connect(_on_draw_shop)
	shop_control.gui_input.connect(_on_gui_input)
	add_child(shop_control)

	if GameManager:
		GameManager.state_changed.connect(_on_state_changed)


func _on_state_changed(_old_s: int, new_s: int) -> void:
	if new_s == GameManager.State.SHOP:
		show_shop()
	elif visible:
		hide_shop()


func show_shop() -> void:
	visible = true
	shop_control.queue_redraw()


func hide_shop() -> void:
	visible = false


func _on_draw_shop() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = ThemeDB.fallback_font

	# Затемненный фон
	shop_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.12, 0.14, 0.20, 0.95))

	# Шапка магазина
	var top_bar: Rect2 = Rect2(0, 0, sw, 80)
	shop_control.draw_rect(top_bar, Color(0.18, 0.20, 0.28))
	shop_control.draw_string(font, Vector2(60, 52), "🏪 МАГАЗИН И РЕМОНТ ПИЦЦЕРИИ", HORIZONTAL_ALIGNMENT_LEFT, 500, 26, Color.WHITE)

	# Баланс игрока в шапке
	var bal_text: String = "💰 Баланс: $%.2f   💎 Кристаллы: %d" % [GameManager.money if GameManager else 100.0, GameManager.gems if GameManager else 10]
	shop_control.draw_string(font, Vector2(600, 52), bal_text, HORIZONTAL_ALIGNMENT_RIGHT, 450, 20, Color(1.0, 0.88, 0.3))

	# Кнопка закрытия шапки (Назад)
	var close_col: Color = Color(0.35, 0.38, 0.48) if not is_hover_close else Color(0.48, 0.52, 0.65)
	shop_control.draw_rect(close_button_rect, close_col)
	shop_control.draw_rect(close_button_rect, Color.WHITE, false, 2.0)
	shop_control.draw_string(font, Vector2(close_button_rect.position.x, close_button_rect.position.y + 32), "✕ Закрыть", HORIZONTAL_ALIGNMENT_CENTER, close_button_rect.size.x, 18, Color.WHITE)

	# Отрисовка вкладок
	for i in range(TAB_NAMES.size()):
		var t_rect: Rect2 = tab_rects[i]
		var is_active: bool = (i == active_tab)
		var t_col: Color = Color(0.85, 0.55, 0.2) if is_active else Color(0.25, 0.28, 0.36)
		shop_control.draw_rect(t_rect, t_col)
		shop_control.draw_rect(t_rect, Color.WHITE if is_active else Color(0.4, 0.45, 0.55), false, 2.0)
		shop_control.draw_string(font, Vector2(t_rect.position.x, t_rect.position.y + 32), TAB_NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, t_rect.size.x, 17, Color.WHITE)

	# Карточки товаров текущей вкладки
	var items: Array = SHOP_ITEMS.get(active_tab, [])
	var start_x: float = 60.0
	var start_y: float = 165.0
	var card_w: float = 360.0
	var card_h: float = 215.0
	var gap_x: float = 40.0
	var gap_y: float = 25.0

	for i in range(items.size()):
		var col: int = i % 3
		var row: int = i / 3
		var c_pos: Vector2 = Vector2(start_x + float(col) * (card_w + gap_x), start_y + float(row) * (card_h + gap_y))
		_draw_item_card(items[i], c_pos, card_w, card_h)

	# Нижняя кнопка 'Начать следующий день'
	var n_col: Color = Color(0.2, 0.65, 0.35) if not is_hover_start_day else Color(0.28, 0.78, 0.42)
	shop_control.draw_rect(start_day_button_rect, n_col)
	shop_control.draw_rect(start_day_button_rect, Color.WHITE, false, 2.5)
	shop_control.draw_string(font, Vector2(start_day_button_rect.position.x, start_day_button_rect.position.y + 34), "☀️ Начать день ➔", HORIZONTAL_ALIGNMENT_CENTER, start_day_button_rect.size.x, 18, Color.WHITE)


func _draw_item_card(item: Dictionary, pos: Vector2, w: float, h: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var c_rect: Rect2 = Rect2(pos, Vector2(w, h))

	var item_id: String = item.id
	var is_bought: bool = _is_item_bought(item)
	var can_afford: bool = (GameManager != null and GameManager.money >= item.price)

	# Фон карточки
	var bg_col: Color = Color(0.22, 0.25, 0.34) if not is_bought else Color(0.18, 0.28, 0.22)
	shop_control.draw_rect(c_rect, bg_col)
	shop_control.draw_rect(c_rect, Color(0.4, 0.45, 0.58) if not is_bought else Color(0.3, 0.7, 0.4), false, 2.0)

	# Иконка
	var icon_box: Rect2 = Rect2(pos.x + 15, pos.y + 15, 50, 50)
	shop_control.draw_rect(icon_box, Color(0.15, 0.17, 0.24))
	shop_control.draw_string(font, Vector2(icon_box.position.x, icon_box.position.y + 38), item.get("icon", "📦"), HORIZONTAL_ALIGNMENT_CENTER, 50, 30, Color.WHITE)

	# Название
	shop_control.draw_string(font, Vector2(pos.x + 75, pos.y + 40), item.name, HORIZONTAL_ALIGNMENT_LEFT, w - 85, 17, Color.WHITE)

	# Описание
	shop_control.draw_string(font, Vector2(pos.x + 15, pos.y + 90), item.desc, HORIZONTAL_ALIGNMENT_LEFT, w - 30, 14, Color(0.8, 0.82, 0.88))

	# Кнопка покупки / Статус
	var btn_rect: Rect2 = Rect2(pos.x + 15, pos.y + h - 55, w - 30, 42)

	if is_bought:
		shop_control.draw_rect(btn_rect, Color(0.2, 0.45, 0.25))
		shop_control.draw_string(font, Vector2(btn_rect.position.x, btn_rect.position.y + 27), "✓ КУПЛЕНО", HORIZONTAL_ALIGNMENT_CENTER, btn_rect.size.x, 16, Color(0.7, 1.0, 0.7))
	else:
		var is_btn_hover: bool = (hovered_item_id == item_id)
		var b_col: Color = Color(0.2, 0.65, 0.35) if can_afford else Color(0.4, 0.4, 0.4)
		if is_btn_hover and can_afford:
			b_col = Color(0.28, 0.8, 0.42)
		shop_control.draw_rect(btn_rect, b_col)
		shop_control.draw_rect(btn_rect, Color.WHITE if can_afford else Color(0.6, 0.6, 0.6), false, 2.0)

		var price_str: String = "Купить: $%.2f" % item.price
		shop_control.draw_string(font, Vector2(btn_rect.position.x, btn_rect.position.y + 27), price_str, HORIZONTAL_ALIGNMENT_CENTER, btn_rect.size.x, 16, Color.WHITE)


func _is_item_bought(item: Dictionary) -> bool:
	if GameManager == null:
		return false
	var item_type: String = item.get("type", "")
	var item_id: String = item.id
	if item_type == "ingredient":
		return GameManager.is_ingredient_unlocked(StringName(item_id))
	else:
		return GameManager.is_upgraded(item_id)


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var pos: Vector2 = event.position
		is_hover_close = close_button_rect.has_point(pos)
		is_hover_start_day = start_day_button_rect.has_point(pos)

		hovered_item_id = ""
		var items: Array = SHOP_ITEMS.get(active_tab, [])
		var start_x: float = 60.0
		var start_y: float = 165.0
		var card_w: float = 360.0
		var card_h: float = 215.0
		var gap_x: float = 40.0
		var gap_y: float = 25.0

		for i in range(items.size()):
			var col: int = i % 3
			var row: int = i / 3
			var c_pos: Vector2 = Vector2(start_x + float(col) * (card_w + gap_x), start_y + float(row) * (card_h + gap_y))
			var btn_rect: Rect2 = Rect2(c_pos.x + 15, c_pos.y + card_h - 55, card_w - 30, 42)
			if btn_rect.has_point(pos):
				hovered_item_id = items[i].id
				break

		shop_control.queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var pos: Vector2 = event.position

		# Вкладки
		for i in range(tab_rects.size()):
			if tab_rects[i].has_point(pos):
				active_tab = i
				shop_control.queue_redraw()
				return

		# Кнопка 'Закрыть' (возврат к отчету)
		if close_button_rect.has_point(pos):
			hide_shop()
			if GameManager:
				GameManager.change_state(GameManager.State.DAY_REPORT)
			return

		# Кнопка 'Начать день'
		if start_day_button_rect.has_point(pos):
			hide_shop()
			if GameManager:
				GameManager.advance_to_next_day()
			return

		# Покупка карточек
		var items: Array = SHOP_ITEMS.get(active_tab, [])
		var start_x: float = 60.0
		var start_y: float = 165.0
		var card_w: float = 360.0
		var card_h: float = 215.0
		var gap_x: float = 40.0
		var gap_y: float = 25.0

		for i in range(items.size()):
			var col: int = i % 3
			var row: int = i / 3
			var c_pos: Vector2 = Vector2(start_x + float(col) * (card_w + gap_x), start_y + float(row) * (card_h + gap_y))
			var btn_rect: Rect2 = Rect2(c_pos.x + 15, c_pos.y + card_h - 55, card_w - 30, 42)
			if btn_rect.has_point(pos):
				_buy_item(items[i])
				return


func _buy_item(item: Dictionary) -> void:
	if _is_item_bought(item):
		return
	if GameManager == null:
		return

	var price: float = item.price
	if GameManager.money < price:
		return

	var item_type: String = item.get("type", "")
	var item_id: String = item.id

	if item_type == "ingredient":
		if GameManager.spend_money(price, false):
			GameManager.unlock_ingredient(StringName(item_id))
			shop_control.queue_redraw()
	else:
		if GameManager.buy_upgrade(item_id, price):
			shop_control.queue_redraw()
