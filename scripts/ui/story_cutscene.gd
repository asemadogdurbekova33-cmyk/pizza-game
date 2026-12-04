class_name StoryCutscene
extends CanvasLayer

## StoryCutscene — Сюжетное вступление: вид на улочку городка,
## заведение соперника напротив и появление Шефа Чезаре с диалогом и печатной анимацией.

signal cutscene_finished()

var cutscene_control: Control = null
var anim_time: float = 0.0

# Диалоговая система
var dialog_index: int = 0
var displayed_text: String = ""
var full_text: String = ""
var text_timer: float = 0.0
var is_typing: bool = false
const TYPE_SPEED: float = 0.035

var dialog_label: Label = null

var continue_button_rect: Rect2 = Rect2(980, 620, 240, 52)
var is_hover_continue: bool = false

# Реплики сюжетной сцены
const DIALOG_LINES: Array[Dictionary] = [
	{
		"speaker": "narrator",
		"name": "История",
		"text": "Солнечный городок Палермо... Здесь ты решил исполнить давнюю мечту — открыть свою маленькую уютную пиццерию!"
	},
	{
		"speaker": "rival",
		"name": "Шеф Чезаре",
		"text": "Так-так-так... И кто это тут у нас? Значит, ты новый владелец этого крошечного местечка?"
	},
	{
		"speaker": "player",
		"name": "Ты",
		"text": "Именно так! Я только начинаю свой путь и верю, что смогу радовать жителей самой вкусной пиццей."
	},
	{
		"speaker": "rival",
		"name": "Шеф Чезаре",
		"text": "Ха-ха! Наивный новичок! Моя пиццерия напротив кормит этот город уже двадцать лет. Никто не превзойдет Чезаре!"
	},
	{
		"speaker": "rival",
		"name": "Шеф Чезаре",
		"text": "Ну что ж, давай проверим твои навыки в деле. Посмотрим, умеешь ли ты вообще готовить нормальную пиццу. Я объявляю открытие твоего первого дня!"
	}
]


func _ready() -> void:
	layer = 31
	visible = false

	cutscene_control = Control.new()
	cutscene_control.name = "CutsceneControl"
	cutscene_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	cutscene_control.mouse_filter = Control.MOUSE_FILTER_STOP
	cutscene_control.draw.connect(_on_draw_cutscene)
	cutscene_control.gui_input.connect(_on_gui_input)
	add_child(cutscene_control)

	# Label для автоматического переноса длинного текста диалога интро
	dialog_label = Label.new()
	dialog_label.name = "DialogLabel"
	dialog_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	dialog_label.add_theme_font_override("font", f)
	dialog_label.add_theme_font_size_override("font_size", 22)
	dialog_label.add_theme_color_override("font_color", Color("#4A3525"))
	dialog_label.add_theme_constant_override("line_spacing", 6)
	dialog_label.position = Vector2(95, 545)
	dialog_label.size = Vector2(860, 125)
	dialog_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dialog_label)


func start_cutscene() -> void:
	visible = true
	anim_time = 0.0
	dialog_index = 0
	_load_dialog_line(0)


func _process(delta: float) -> void:
	if visible:
		anim_time += delta

		# Печатная машинка
		if is_typing:
			text_timer += delta
			var chars_to_show: int = int(text_timer / TYPE_SPEED)
			if chars_to_show >= full_text.length():
				displayed_text = full_text
				is_typing = false
			else:
				displayed_text = full_text.substr(0, chars_to_show)

		cutscene_control.queue_redraw()
		if dialog_label:
			dialog_label.text = displayed_text


func _load_dialog_line(idx: int) -> void:
	if idx >= DIALOG_LINES.size():
		_finish_cutscene()
		return

	dialog_index = idx
	var item: Dictionary = DIALOG_LINES[dialog_index]
	full_text = item.text
	displayed_text = ""
	text_timer = 0.0
	is_typing = true


func _finish_cutscene() -> void:
	visible = false
	cutscene_finished.emit()
	if GameManager:
		GameManager.start_day_one()


func _on_draw_cutscene() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = ThemeDB.fallback_font

	# 1. Фон улицы городка (небо, солнце, мостовая)
	cutscene_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.92, 0.85, 0.78))
	# Небо
	cutscene_control.draw_rect(Rect2(0, 0, sw, 320), Color(0.72, 0.85, 0.95))
	# Солнце
	cutscene_control.draw_circle(Vector2(640, 100), 55.0, Color(1.0, 0.92, 0.65))

	# 2. Здание соперника (Шеф Чезаре) СЛЕВА
	_draw_rival_building(Rect2(50, 100, 380, 360))

	# 3. Здание игрока СПРАВА
	_draw_player_building(Rect2(850, 120, 380, 340))

	# 4. Улица посередине с деревьями и фонарями
	cutscene_control.draw_rect(Rect2(0, 440, sw, 280), Color(0.75, 0.70, 0.65))
	title_draw_cobbles(cutscene_control)

	# 5. Шеф Чезаре стоит в центре улицы
	_draw_rival_character(Vector2(640, 430))

	# 6. Диалоговое окно снизу
	_draw_dialog_box(font)


func title_draw_cobbles(ci: Control) -> void:
	for r in range(4):
		var y: float = 460.0 + float(r) * 60.0
		for c in range(22):
			var x: float = float(c) * 60.0 + (30.0 if (r % 2 == 1) else 0.0)
			ci.draw_rect(Rect2(x, y, 52, 28), Color(0.70, 0.65, 0.60))
			ci.draw_rect(Rect2(x, y, 52, 28), Color(0.62, 0.58, 0.52), false, 1.5)


func _draw_rival_building(box: Rect2) -> void:
	# Большое помпезное здание
	cutscene_control.draw_rect(box, Color(0.85, 0.40, 0.35))
	cutscene_control.draw_rect(box, Color(0.55, 0.25, 0.20), false, 4.0)

	# Огромная золотая вывеска
	var sign_box: Rect2 = Rect2(box.position.x + 20, box.position.y + 30, box.size.x - 40, 60)
	cutscene_control.draw_rect(sign_box, Color(0.20, 0.22, 0.28))
	cutscene_control.draw_rect(sign_box, Color(1.0, 0.85, 0.25), false, 3.0)
	var font: Font = ThemeDB.fallback_font
	cutscene_control.draw_string(font, Vector2(sign_box.position.x, sign_box.position.y + 40), "GRAND PIZZA ЧЕЗАРЕ", HORIZONTAL_ALIGNMENT_CENTER, sign_box.size.x, 18, Color(1.0, 0.85, 0.25))

	# Итальянские флажки
	for f in range(6):
		var fx: float = box.position.x + 40.0 + float(f) * 50.0
		var fy: float = box.position.y + 110.0
		cutscene_control.draw_rect(Rect2(fx, fy, 12, 20), Color.FOREST_GREEN)
		cutscene_control.draw_rect(Rect2(fx + 12, fy, 12, 20), Color.WHITE)
		cutscene_control.draw_rect(Rect2(fx + 24, fy, 12, 20), Color.RED)


func _draw_player_building(box: Rect2) -> void:
	# Фасад пиццерии игрока в стиле референса (кусочки пиццы на крыше, вывеска PIZZA и лента WELCOME)
	var root_pos: Vector2 = Vector2(box.position.x + box.size.x * 0.5, box.position.y + 110.0)
	var wobble_slow: float = sin(anim_time * 2.2) * 2.5
	var wobble_pizza: float = sin(anim_time * 3.5) * 4.0

	# Ломтики пиццы на крыше
	var p_tri: PackedVector2Array = [
		root_pos + Vector2(20, -110) + Vector2(0, wobble_pizza * 0.7),
		root_pos + Vector2(100, -20) + Vector2(0, wobble_pizza * 0.7),
		root_pos + Vector2(0, -10) + Vector2(0, wobble_pizza * 0.7)
	]
	cutscene_control.draw_line(p_tri[0], p_tri[1], Color(0.85, 0.55, 0.28), 12.0)
	cutscene_control.draw_colored_polygon(p_tri, Color(0.98, 0.88, 0.55))
	cutscene_control.draw_polyline(PackedVector2Array([p_tri[0], p_tri[1], p_tri[2], p_tri[0]]), Color(0.45, 0.25, 0.12), 2.5)
	cutscene_control.draw_circle(root_pos + Vector2(45, -55) + Vector2(0, wobble_pizza * 0.7), 10.0, Color(0.88, 0.26, 0.20))
	cutscene_control.draw_circle(root_pos + Vector2(70, -35) + Vector2(0, wobble_pizza * 0.7), 9.0, Color(0.88, 0.26, 0.20))

	# Красная дугообразная вывеска "PIZZA"
	var sign_box: Rect2 = Rect2(root_pos.x - 140, root_pos.y - 120 + wobble_slow, 280, 85)
	var sign_s: StyleBoxFlat = StyleBoxFlat.new()
	sign_s.bg_color = Color(0.94, 0.26, 0.16)
	sign_s.border_color = Color(0.40, 0.12, 0.08)
	sign_s.set_border_width_all(4)
	sign_s.corner_radius_top_left = 45
	sign_s.corner_radius_top_right = 35
	sign_s.corner_radius_bottom_left = 14
	sign_s.corner_radius_bottom_right = 14
	cutscene_control.draw_style_box(sign_s, sign_box)

	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	cutscene_control.draw_string(font, Vector2(sign_box.position.x, sign_box.position.y + 55), "PIZZA", HORIZONTAL_ALIGNMENT_CENTER, sign_box.size.x, 38, Color(0.98, 0.94, 0.86))

	# Корпус здания
	var b_rect: Rect2 = Rect2(box.position.x + 15, box.position.y + 45, box.size.x - 30, box.size.y - 45)
	var h_s: StyleBoxFlat = StyleBoxFlat.new()
	h_s.bg_color = Color(0.85, 0.44, 0.32)
	h_s.border_color = Color(0.38, 0.20, 0.14)
	h_s.set_border_width_all(3)
	h_s.set_corner_radius_all(12)
	cutscene_control.draw_style_box(h_s, b_rect)

	# Окна-витрины с голубым стеклом
	cutscene_control.draw_rect(Rect2(b_rect.position.x + 20, b_rect.position.y + 25, 90, 75), Color(0.55, 0.72, 0.85))
	cutscene_control.draw_rect(Rect2(b_rect.position.x + 20, b_rect.position.y + 25, 90, 75), Color(0.24, 0.16, 0.14), false, 3.0)
	cutscene_control.draw_rect(Rect2(b_rect.position.x + b_rect.size.x - 110, b_rect.position.y + 25, 90, 75), Color(0.55, 0.72, 0.85))
	cutscene_control.draw_rect(Rect2(b_rect.position.x + b_rect.size.x - 110, b_rect.position.y + 25, 90, 75), Color(0.24, 0.16, 0.14), false, 3.0)

	# Дверь
	var d_rect: Rect2 = Rect2(root_pos.x - 38, b_rect.position.y + 20, 76, 140)
	cutscene_control.draw_rect(d_rect, Color(0.52, 0.68, 0.82))
	cutscene_control.draw_rect(d_rect, Color(0.24, 0.16, 0.14), false, 3.0)

	# Лента "WELCOME"
	var rib_rect: Rect2 = Rect2(root_pos.x - 90, b_rect.position.y - 12 + wobble_slow * 0.5, 180, 40)
	var rib_s: StyleBoxFlat = StyleBoxFlat.new()
	rib_s.bg_color = Color(0.92, 0.28, 0.18)
	rib_s.border_color = Color(0.42, 0.14, 0.10)
	rib_s.set_border_width_all(2)
	rib_s.set_corner_radius_all(10)
	cutscene_control.draw_style_box(rib_s, rib_rect)
	cutscene_control.draw_string(font, Vector2(rib_rect.position.x, rib_rect.position.y + 28), "WELCOME", HORIZONTAL_ALIGNMENT_CENTER, rib_rect.size.x, 18, Color.WHITE)

	# Клумбы с цветами под окнами
	for f_x in [b_rect.position.x + 15, b_rect.position.x + b_rect.size.x - 115]:
		cutscene_control.draw_rect(Rect2(f_x, b_rect.position.y + 115, 100, 28), Color(0.96, 0.94, 0.90))
		cutscene_control.draw_rect(Rect2(f_x, b_rect.position.y + 115, 100, 28), Color(0.35, 0.20, 0.14), false, 2.0)
		for fl in range(4):
			cutscene_control.draw_circle(Vector2(f_x + 14 + float(fl) * 24, b_rect.position.y + 112 + sin(anim_time * 4.0 + float(fl)) * 2.0), 5.0, Color(1.0, 0.82, 0.25))

	# Штендер слева
	cutscene_control.draw_rect(Rect2(box.position.x - 30, box.position.y + 115, 40, 75), Color(0.38, 0.20, 0.14))
	cutscene_control.draw_rect(Rect2(box.position.x - 26, box.position.y + 120, 32, 58), Color(0.18, 0.18, 0.20))
	cutscene_control.draw_string(font, Vector2(box.position.x - 26, box.position.y + 142), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, 32, 9, Color(0.40, 0.85, 0.45))


## Отрисовка колоритного соперника (Шеф Чезаре)
func _draw_rival_character(pos: Vector2) -> void:
	var float_y: float = sin(anim_time * 3.0) * 4.0
	var cx: float = pos.x
	var cy: float = pos.y + float_y

	# Тело в белом поварском кителе
	cutscene_control.draw_rect(Rect2(cx - 35, cy - 30, 70, 75), Color(0.98, 0.98, 1.0))
	cutscene_control.draw_rect(Rect2(cx - 35, cy - 30, 70, 75), Color(0.7, 0.7, 0.75), false, 2.0)
	# Красный шейный платок
	cutscene_control.draw_colored_polygon(PackedVector2Array([Vector2(cx - 15, cy - 30), Vector2(cx + 15, cy - 30), Vector2(cx, cy - 10)]), Color(0.85, 0.15, 0.15))

	# Голова
	cutscene_control.draw_circle(Vector2(cx, cy - 65), 32.0, Color(0.96, 0.78, 0.65))

	# Большой белый поварской колпак со складками
	var hat_base: Rect2 = Rect2(cx - 32, cy - 110, 64, 25)
	cutscene_control.draw_rect(hat_base, Color(0.95, 0.95, 0.98))
	cutscene_control.draw_circle(Vector2(cx - 20, cy - 125), 20.0, Color(0.98, 0.98, 1.0))
	cutscene_control.draw_circle(Vector2(cx, cy - 135), 24.0, Color(0.98, 0.98, 1.0))
	cutscene_control.draw_circle(Vector2(cx + 20, cy - 125), 20.0, Color(0.98, 0.98, 1.0))

	# Глаза с надменным прищуром
	cutscene_control.draw_line(Vector2(cx - 16, cy - 70), Vector2(cx - 6, cy - 68), Color(0.2, 0.2, 0.2), 3.0)
	cutscene_control.draw_line(Vector2(cx + 6, cy - 68), Vector2(cx + 16, cy - 70), Color(0.2, 0.2, 0.2), 3.0)

	# Густые закрученные черные усы
	var stache: PackedVector2Array = [
		Vector2(cx - 24, cy - 54),
		Vector2(cx - 10, cy - 58),
		Vector2(cx, cy - 55),
		Vector2(cx + 10, cy - 58),
		Vector2(cx + 24, cy - 54),
		Vector2(cx + 14, cy - 48),
		Vector2(cx, cy - 51),
		Vector2(cx - 14, cy - 48)
	]
	cutscene_control.draw_colored_polygon(stache, Color(0.12, 0.10, 0.10))

	# Самодовольная ухмылка
	cutscene_control.draw_arc(Vector2(cx + 4, cy - 45), 8.0, 0.2, PI - 0.4, 10, Color(0.4, 0.2, 0.2), 2.5)


func _draw_dialog_box(font: Font) -> void:
	var item: Dictionary = DIALOG_LINES[dialog_index]
	var speaker: String = item.name

	# Диалоговое окно внизу экрана: крафтовая бумага #FDF6E3, коричневая рамка #D4B996, скругление 16px
	var d_rect: Rect2 = Rect2(60, 500, 1160, 190)

	# Мягкая тень карточки
	var shadow_s: StyleBoxFlat = StyleBoxFlat.new()
	shadow_s.bg_color = Color(0.29, 0.21, 0.15, 0.16)
	shadow_s.set_corner_radius_all(16)
	cutscene_control.draw_style_box(shadow_s, Rect2(d_rect.position + Vector2(2, 6), d_rect.size))

	var card_s: StyleBoxFlat = StyleBoxFlat.new()
	card_s.bg_color = Color("#FDF6E3")
	card_s.border_color = Color("#D4B996")
	card_s.set_border_width_all(3)
	card_s.set_corner_radius_all(16)
	cutscene_control.draw_style_box(card_s, d_rect)

	# Имя говорящего (уютный терракотовый бейдж с мягкими углами)
	var name_box: Rect2 = Rect2(90, 480, 220, 38)
	var name_s: StyleBoxFlat = StyleBoxFlat.new()
	name_s.bg_color = Color(0.82, 0.42, 0.30)
	name_s.border_color = Color("#4A3525")
	name_s.set_border_width_all(2)
	name_s.set_corner_radius_all(10)
	cutscene_control.draw_style_box(name_s, name_box)
	cutscene_control.draw_string(font, Vector2(name_box.position.x, name_box.position.y + 26), speaker, HORIZONTAL_ALIGNMENT_CENTER, name_box.size.x, 18, Color("#FDF6E3"))

	# Текст отображается через dialog_label с автоматическим переносом по словам (Word Wrap)

	# Объемная кнопка продолжения "Далее ➔" (оливково-зеленый оттенок с нижней тенью)
	var btn_col: Color = Color(0.35, 0.68, 0.40) if not is_hover_continue else Color(0.42, 0.78, 0.48)
	var btn_shadow: Rect2 = Rect2(continue_button_rect.position + Vector2(0, 4), continue_button_rect.size)
	var b_shadow_s: StyleBoxFlat = StyleBoxFlat.new()
	b_shadow_s.bg_color = Color(0.18, 0.40, 0.22)
	b_shadow_s.set_corner_radius_all(14)
	cutscene_control.draw_style_box(b_shadow_s, btn_shadow)

	var btn_s: StyleBoxFlat = StyleBoxFlat.new()
	btn_s.bg_color = btn_col
	btn_s.border_color = Color("#4A3525")
	btn_s.set_border_width_all(2)
	btn_s.set_corner_radius_all(14)
	cutscene_control.draw_style_box(btn_s, continue_button_rect)

	var label: String = "Начать день 1 ➔" if (dialog_index == DIALOG_LINES.size() - 1) else "Далее ➔"
	cutscene_control.draw_string(font, Vector2(continue_button_rect.position.x, continue_button_rect.position.y + 34), label, HORIZONTAL_ALIGNMENT_CENTER, continue_button_rect.size.x, 18, Color("#FDF6E3"))


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var was_hover: bool = is_hover_continue
		is_hover_continue = continue_button_rect.has_point(event.position)
		if was_hover != is_hover_continue:
			cutscene_control.queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if is_typing:
			# Первое нажатие во время печати: мгновенно завершить печать всей фразы
			displayed_text = full_text
			is_typing = false
			if dialog_label:
				dialog_label.text = displayed_text
			cutscene_control.queue_redraw()
		else:
			# Второе нажатие (или когда текст уже напечатан): перейти к следующей реплике
			_load_dialog_line(dialog_index + 1)

