class_name RecipeBook
extends CanvasLayer

## RecipeBook — Книга рецептов и коллекция (1280x720).
## Открывается при нажатии на блокнот в углу экрана.
## Показывает карточки рецептов с зарисовками, составом и описанием.

signal closed

var is_open: bool = false
var book_control: Control = null
var close_btn_rect: Rect2 = Rect2(920, 95, 45, 45)
var is_hover_close: bool = false

# Список рецептов в коллекции
const RECIPES_CATALOG: Array[Dictionary] = [
	{
		"key": "cheese",
		"title": "Сырная пицца",
		"desc": "Нежное хрустящее тесто, насыщенный томатный соус и тянущаяся моцарелла.",
		"ingredients": "Тесто + Соус + Сыр",
		"icon": "🧀",
		"color": Color(0.98, 0.88, 0.42)
	},
	{
		"key": "pepperoni",
		"title": "Пепперони",
		"desc": "Всемирная классика с аппетитными румяными кружочками пряной колбаски.",
		"ingredients": "Тесто + Соус + Сыр + Пепперони (18 шт)",
		"icon": "🍕",
		"color": Color(0.88, 0.32, 0.25)
	},
	{
		"key": "marinara",
		"title": "Маринара",
		"desc": "Традиционная итальянская лепешка, щедро политая сочным томатным соусом без сыра.",
		"ingredients": "Обычное тесто + Томатный соус",
		"icon": "🍅",
		"color": Color(0.85, 0.22, 0.18)
	},
	{
		"key": "half_half",
		"title": "Половинка (Инь-Янь)",
		"desc": "Идеальная гармония вкусов: одна половина сырная, вторая с острой пепперони.",
		"ingredients": "Соус + Сыр + Пепперони строго на 1/2",
		"icon": "☯️",
		"color": Color(0.95, 0.65, 0.30)
	},
	{
		"key": "smiley",
		"title": "Пицца-Смайлик",
		"desc": "Пицца, которая дарит радость! Пепперони выложена в виде глазок и доброй улыбки.",
		"ingredients": "Соус + Сыр + Пепперони в виде рожицы",
		"icon": "😊",
		"color": Color(1.0, 0.78, 0.35)
	}
]


func _ready() -> void:
	visible = false
	layer = 35

	book_control = Control.new()
	book_control.name = "BookControl"
	book_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	book_control.mouse_filter = Control.MOUSE_FILTER_STOP
	book_control.draw.connect(_on_draw_book)
	book_control.gui_input.connect(_on_gui_input)
	add_child(book_control)


func open_book() -> void:
	is_open = true
	visible = true
	if book_control:
		book_control.queue_redraw()


func close_book() -> void:
	is_open = false
	visible = false
	closed.emit()


func _on_draw_book() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font

	# Затемнение заднего плана
	book_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.12, 0.10, 0.08, 0.65))

	# Основная тетрадь / открытый блокнот в стиле крафтовой бумаги
	var book_rect: Rect2 = Rect2(280, 80, 720, 560)

	# Мягкая внешняя тень блокнота
	var shadow_style: StyleBoxFlat = StyleBoxFlat.new()
	shadow_style.bg_color = Color(0, 0, 0, 0.25)
	shadow_style.set_corner_radius_all(24)
	book_control.draw_style_box(shadow_style, Rect2(book_rect.position + Vector2(3, 6), book_rect.size))

	# Кожаная обложка блокнота (теплый коричневый)
	var cover_style: StyleBoxFlat = StyleBoxFlat.new()
	cover_style.bg_color = Color(0.48, 0.32, 0.20)
	cover_style.border_color = Color(0.32, 0.20, 0.12)
	cover_style.set_border_width_all(4)
	cover_style.set_corner_radius_all(24)
	book_control.draw_style_box(cover_style, book_rect)

	# Внутренние крафтовые страницы
	var page_rect: Rect2 = Rect2(book_rect.position.x + 16, book_rect.position.y + 16, book_rect.size.x - 32, book_rect.size.y - 32)
	var page_style: StyleBoxFlat = StyleBoxFlat.new()
	page_style.bg_color = Color("#FDF6E3") # Сливочный / крафтовый
	page_style.border_color = Color("#D4B996")
	page_style.set_border_width_all(3)
	page_style.set_corner_radius_all(18)
	book_control.draw_style_box(page_style, page_rect)

	# Спираль / кольца блокнота слева
	for i in range(12):
		var ring_y: float = page_rect.position.y + 35 + float(i) * 40
		book_control.draw_circle(Vector2(page_rect.position.x + 18, ring_y), 6.0, Color(0.35, 0.38, 0.42))
		book_control.draw_circle(Vector2(page_rect.position.x + 18, ring_y), 3.5, Color("#FDF6E3"))

	# Заголовок блокнота
	book_control.draw_string(font, Vector2(page_rect.position.x + 50, page_rect.position.y + 44), "📖 КНИГА РЕЦЕПТОВ И КОЛЛЕКЦИЯ", HORIZONTAL_ALIGNMENT_LEFT, 500, 22, Color("#4A3525"))

	# Подсчет открытых рецептов
	var unlocked_count: int = 0
	for item in RECIPES_CATALOG:
		if GameManager and GameManager.unlocked_recipes.get(item["key"], false):
			unlocked_count += 1
	var progress_str: String = "Открыто: %d / %d" % [unlocked_count, RECIPES_CATALOG.size()]
	book_control.draw_string(font, Vector2(page_rect.position.x + page_rect.size.x - 220, page_rect.position.y + 44), progress_str, HORIZONTAL_ALIGNMENT_RIGHT, 150, 16, Color(0.55, 0.40, 0.28))

	# Разделитель
	book_control.draw_line(Vector2(page_rect.position.x + 45, page_rect.position.y + 58), Vector2(page_rect.position.x + page_rect.size.x - 45, page_rect.position.y + 58), Color("#D4B996"), 2.0)

	# Кнопка закрытия [X]
	close_btn_rect = Rect2(page_rect.position.x + page_rect.size.x - 48, page_rect.position.y + 12, 36, 36)
	var x_col: Color = Color(0.85, 0.25, 0.20) if is_hover_close else Color(0.70, 0.20, 0.15)
	book_control.draw_circle(close_btn_rect.position + close_btn_rect.size * 0.5, 16.0, x_col)
	book_control.draw_string(font, Vector2(close_btn_rect.position.x, close_btn_rect.position.y + 24), "✕", HORIZONTAL_ALIGNMENT_CENTER, close_btn_rect.size.x, 18, Color.WHITE)

	# Список карточек рецептов
	var start_y: float = page_rect.position.y + 75
	var card_h: float = 78.0
	var card_gap: float = 12.0
	var card_w: float = page_rect.size.x - 90
	var card_x: float = page_rect.position.x + 50

	for i in range(RECIPES_CATALOG.size()):
		var r_data: Dictionary = RECIPES_CATALOG[i]
		var is_unlocked: bool = GameManager and GameManager.unlocked_recipes.get(r_data["key"], false)
		var c_rect: Rect2 = Rect2(card_x, start_y + float(i) * (card_h + card_gap), card_w, card_h)

		_draw_recipe_card(c_rect, r_data, is_unlocked)


func _draw_recipe_card(box: Rect2, data: Dictionary, is_unlocked: bool) -> void:
	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font

	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color(1.0, 1.0, 1.0, 0.85) if is_unlocked else Color(0.92, 0.90, 0.86, 0.6)
	card_style.border_color = Color("#D4B996") if is_unlocked else Color(0.78, 0.74, 0.70)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(14)
	book_control.draw_style_box(card_style, box)

	var icon_box: Rect2 = Rect2(box.position.x + 12, box.position.y + 10, 58, 58)
	var icon_bg: StyleBoxFlat = StyleBoxFlat.new()
	icon_bg.bg_color = data["color"] if is_unlocked else Color(0.75, 0.72, 0.68)
	icon_bg.set_corner_radius_all(12)
	book_control.draw_style_box(icon_bg, icon_box)

	if is_unlocked:
		# Иконка и зарисовка
		book_control.draw_string(font, Vector2(icon_box.position.x, icon_box.position.y + 40), data["icon"], HORIZONTAL_ALIGNMENT_CENTER, icon_box.size.x, 28, Color.WHITE)

		# Название рецепта
		book_control.draw_string(font, Vector2(box.position.x + 82, box.position.y + 26), data["title"], HORIZONTAL_ALIGNMENT_LEFT, 320, 17, Color("#4A3525"))

		# Ингредиенты
		book_control.draw_string(font, Vector2(box.position.x + 82, box.position.y + 46), "📌 " + data["ingredients"], HORIZONTAL_ALIGNMENT_LEFT, 480, 13, Color(0.55, 0.35, 0.18))

		# Краткое описание / зарисовка
		book_control.draw_string(font, Vector2(box.position.x + 82, box.position.y + 66), data["desc"], HORIZONTAL_ALIGNMENT_LEFT, 500, 12, Color(0.40, 0.40, 0.40))

		# Зеленая галочка "Изучено"
		book_control.draw_string(font, Vector2(box.position.x + box.size.x - 90, box.position.y + 44), "✓ Открыт", HORIZONTAL_ALIGNMENT_RIGHT, 80, 13, Color(0.20, 0.65, 0.25))
	else:
		# Скрытый рецепт
		book_control.draw_string(font, Vector2(icon_box.position.x, icon_box.position.y + 40), "🔒", HORIZONTAL_ALIGNMENT_CENTER, icon_box.size.x, 26, Color.WHITE)
		book_control.draw_string(font, Vector2(box.position.x + 82, box.position.y + 34), "??? Неизвестный рецепт", HORIZONTAL_ALIGNMENT_LEFT, 350, 16, Color(0.55, 0.50, 0.45))
		book_control.draw_string(font, Vector2(box.position.x + 82, box.position.y + 56), "Приготовьте этот вид пиццы клиенту без ошибок, чтобы открыть карточку!", HORIZONTAL_ALIGNMENT_LEFT, 480, 13, Color(0.65, 0.60, 0.55))


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var old_hover: bool = is_hover_close
		is_hover_close = close_btn_rect.has_point(event.position)
		if old_hover != is_hover_close:
			book_control.queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if close_btn_rect.has_point(event.position):
			close_book()
			get_viewport().set_input_as_handled()
		elif not Rect2(280, 80, 720, 560).has_point(event.position):
			# Клик вне книги закрывает её
			close_book()
			get_viewport().set_input_as_handled()

