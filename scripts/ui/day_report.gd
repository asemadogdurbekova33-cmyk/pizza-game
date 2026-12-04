class_name DayReport
extends CanvasLayer

## DayReport — Экран финансового отчета в конце рабочего дня (1280x720 альбомный формат).
## Показывает сколько денег заработано, СКОЛЬКО УШЛО НА ИНГРЕДИЕНТЫ, аренду и ИТОГОВУЮ ПРИБЫЛЬ.
## Предоставляет кнопки перехода в магазин ремонта/ингредиентов или к следующему дню.

var total_revenue: float = 0.0
var total_tips: float = 0.0
var ingredient_expenses: float = 0.0
var rent_cost: float = 35.00
var net_profit: float = 0.0
var day_number: int = 1
var happy_customers: int = 0
var total_customers: int = 0

# Элементы управления
var report_control: Control = null

# Области кнопок
var shop_button_rect: Rect2 = Rect2(360, 580, 260, 58)
var next_day_button_rect: Rect2 = Rect2(660, 580, 260, 58)

var is_hover_shop: bool = false
var is_hover_next_day: bool = false


func _ready() -> void:
	visible = false
	layer = 21

	report_control = Control.new()
	report_control.name = "ReportControl"
	report_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	report_control.mouse_filter = Control.MOUSE_FILTER_STOP
	report_control.draw.connect(_on_draw_report)
	report_control.gui_input.connect(_on_gui_input)
	add_child(report_control)

	if GameManager:
		GameManager.state_changed.connect(_on_state_changed)


func _on_state_changed(_old_s: int, new_s: int) -> void:
	if new_s == GameManager.State.DAY_REPORT:
		show_report()
	elif visible and new_s != GameManager.State.SHOP:
		hide_report()


func show_report() -> void:
	if GameManager:
		day_number = GameManager.day
		rent_cost = GameManager.daily_rent
		total_revenue = GameManager.daily_earnings - GameManager.daily_tips
		total_tips = GameManager.daily_tips
		ingredient_expenses = GameManager.daily_ingredient_expenses
		total_customers = GameManager.customers_served_today
		happy_customers = GameManager.happy_customers_today
		net_profit = (total_revenue + total_tips) - ingredient_expenses - rent_cost

	visible = true
	report_control.queue_redraw()


func hide_report() -> void:
	visible = false


func _on_draw_report() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = ThemeDB.fallback_font

	# Затемнение заднего плана
	report_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.0, 0.0, 0.0, 0.65))

	# Центральный планшет-квитанция
	var pad_rect: Rect2 = Rect2(320, 45, 640, 630)
	# Деревянная подложка планшета
	report_control.draw_rect(pad_rect, Color(0.38, 0.24, 0.14))
	report_control.draw_rect(pad_rect, Color(0.25, 0.15, 0.08), false, 4.0)

	# Металлический зажим планшета сверху
	var clip_rect: Rect2 = Rect2(560, 30, 160, 35)
	report_control.draw_rect(clip_rect, Color(0.7, 0.72, 0.75))
	report_control.draw_rect(clip_rect, Color(0.45, 0.47, 0.5), false, 2.0)
	report_control.draw_circle(Vector2(640, 47), 7.0, Color(0.2, 0.2, 0.2))

	# Бумажный чек
	var paper_rect: Rect2 = Rect2(345, 75, 590, 480)
	report_control.draw_rect(paper_rect, Color(0.98, 0.96, 0.90))
	report_control.draw_rect(paper_rect, Color(0.85, 0.82, 0.75), false, 2.0)

	# Заголовок чека
	var header_y: float = 120.0
	report_control.draw_string(font, Vector2(345, header_y), "ФИНАНСОВЫЙ ОТЧЕТ — ДЕНЬ %d" % day_number, HORIZONTAL_ALIGNMENT_CENTER, 590, 24, Color(0.2, 0.2, 0.2))

	# Разделительная линия
	report_control.draw_line(Vector2(370, header_y + 15), Vector2(910, header_y + 15), Color(0.7, 0.68, 0.62), 2.0)

	# Статьи доходов и расходов
	var row_y: float = header_y + 55.0
	var line_spacing: float = 40.0

	# 1. Выручка от заказов
	_draw_line_item("Выручка от пиццы:", "+$%.2f" % total_revenue, row_y, Color(0.15, 0.55, 0.2))
	row_y += line_spacing

	# 2. Чаевые
	_draw_line_item("Чаевые клиентов:", "+$%.2f" % total_tips, row_y, Color(0.15, 0.55, 0.2))
	row_y += line_spacing

	# 3. РАСХОДЫ НА ИНГРЕДИЕНТЫ (выделено!)
	_draw_line_item("Расходы на ингредиенты:", "-$%.2f" % ingredient_expenses, row_y, Color(0.8, 0.2, 0.15), true)
	row_y += line_spacing

	# 4. Аренда помещения
	_draw_line_item("Аренда пиццерии:", "-$%.2f" % rent_cost, row_y, Color(0.8, 0.2, 0.15))
	row_y += line_spacing

	# Итоговая черта
	report_control.draw_line(Vector2(370, row_y + 5), Vector2(910, row_y + 5), Color(0.3, 0.3, 0.3), 3.0)
	row_y += 45.0

	# 5. ИТОГОВАЯ ПРИБЫЛЬ
	var profit_color: Color = Color(0.12, 0.65, 0.18) if net_profit >= 0.0 else Color(0.85, 0.15, 0.15)
	var sign_str: String = "+$" if net_profit >= 0.0 else "-$"
	var profit_text: String = "%s%.2f" % [sign_str, absf(net_profit)]

	report_control.draw_string(font, Vector2(370, row_y), "ИТОГОВАЯ ПРИБЫЛЬ:", HORIZONTAL_ALIGNMENT_LEFT, 300, 22, Color(0.15, 0.15, 0.15))
	report_control.draw_string(font, Vector2(650, row_y), profit_text, HORIZONTAL_ALIGNMENT_RIGHT, 260, 24, profit_color)
	row_y += 45.0

	# Довольные посетители
	var rating_str: String = "Довольных посетителей: %d из %d" % [happy_customers, maxi(1, total_customers)]
	report_control.draw_string(font, Vector2(345, row_y), rating_str, HORIZONTAL_ALIGNMENT_CENTER, 590, 16, Color(0.4, 0.4, 0.4))

	# Звездочки
	var stars_y: float = row_y + 15.0
	for i in range(5):
		var star_pos: Vector2 = Vector2(580 + float(i) * 26.0, stars_y)
		var is_gold: bool = (float(happy_customers) / float(maxi(1, total_customers))) >= (float(i + 1) * 0.2)
		var star_color: Color = Color(1.0, 0.8, 0.1) if is_gold else Color(0.75, 0.75, 0.75)
		report_control.draw_string(font, star_pos, "★", HORIZONTAL_ALIGNMENT_CENTER, 24, 22, star_color)

	# Кнопки
	# Кнопка 'Магазин и Ремонт'
	var shop_col: Color = Color(0.85, 0.55, 0.2) if not is_hover_shop else Color(0.95, 0.65, 0.25)
	report_control.draw_rect(shop_button_rect, shop_col)
	report_control.draw_rect(shop_button_rect, Color.WHITE, false, 2.5)
	report_control.draw_string(font, Vector2(shop_button_rect.position.x, shop_button_rect.position.y + 36), "🏪 Ремонт и Магазин", HORIZONTAL_ALIGNMENT_CENTER, shop_button_rect.size.x, 18, Color.WHITE)

	# Кнопка 'Следующий день'
	var next_col: Color = Color(0.2, 0.65, 0.35) if not is_hover_next_day else Color(0.28, 0.78, 0.42)
	report_control.draw_rect(next_day_button_rect, next_col)
	report_control.draw_rect(next_day_button_rect, Color.WHITE, false, 2.5)
	report_control.draw_string(font, Vector2(next_day_button_rect.position.x, next_day_button_rect.position.y + 36), "☀️ Следующий день ➔", HORIZONTAL_ALIGNMENT_CENTER, next_day_button_rect.size.x, 18, Color.WHITE)


func _draw_line_item(label: String, val: String, y: float, val_col: Color, highlight: bool = false) -> void:
	var font: Font = ThemeDB.fallback_font
	if highlight:
		# Мягкий фон под строкой расходов на ингредиенты
		report_control.draw_rect(Rect2(365, y - 22, 550, 30), Color(1.0, 0.92, 0.88))
	report_control.draw_string(font, Vector2(375, y), label, HORIZONTAL_ALIGNMENT_LEFT, 320, 18, Color(0.2, 0.2, 0.2))
	report_control.draw_string(font, Vector2(650, y), val, HORIZONTAL_ALIGNMENT_RIGHT, 255, 19, val_col)


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var old_shop: bool = is_hover_shop
		var old_next: bool = is_hover_next_day
		is_hover_shop = shop_button_rect.has_point(event.position)
		is_hover_next_day = next_day_button_rect.has_point(event.position)
		if old_shop != is_hover_shop or old_next != is_hover_next_day:
			report_control.queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if shop_button_rect.has_point(event.position):
			hide_report()
			if GameManager:
				GameManager.change_state(GameManager.State.SHOP)
		elif next_day_button_rect.has_point(event.position):
			hide_report()
			if GameManager:
				GameManager.advance_to_next_day()
