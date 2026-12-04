class_name TitleScreen
extends CanvasLayer

## TitleScreen — Стартовый экран с очаровательной иллюстрацией пиццерии,
## анимированными облаками, теплым светом, кнопкой старта и окном настроек.

signal start_game_clicked()

var title_control: Control = null
var anim_time: float = 0.0

# Области кнопок
var start_button_rect: Rect2 = Rect2(480, 550, 320, 64)
var settings_button_rect: Rect2 = Rect2(520, 626, 240, 48)

# Окно настроек
var show_settings: bool = false
var settings_rect: Rect2 = Rect2(440, 200, 400, 320)
var btn_sound_rect: Rect2 = Rect2(480, 270, 320, 45)
var btn_music_rect: Rect2 = Rect2(480, 330, 320, 45)
var btn_reset_rect: Rect2 = Rect2(480, 390, 320, 45)
var btn_close_settings_rect: Rect2 = Rect2(480, 455, 320, 45)

var hovered_button: String = ""


func _ready() -> void:
	layer = 30
	visible = true

	title_control = Control.new()
	title_control.name = "TitleControl"
	title_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_control.mouse_filter = Control.MOUSE_FILTER_STOP
	title_control.draw.connect(_on_draw_title)
	title_control.gui_input.connect(_on_gui_input)
	add_child(title_control)


func _process(delta: float) -> void:
	if visible:
		anim_time += delta
		title_control.queue_redraw()


func _on_draw_title() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = ThemeDB.fallback_font

	# 1. Пастельное утреннее небо (градиент)
	title_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.98, 0.88, 0.82))
	# Нежный градиент к сиреневому сверху
	title_control.draw_rect(Rect2(0, 0, sw, 360), Color(0.85, 0.78, 0.90, 0.5))

	# 2. Анимированные облака
	_draw_clouds()

	# 3. Силуэты далекого городка
	_draw_town_silhouettes()

	# 4. Мощеная улочка снизу
	_draw_cobblestone_street()

	# 5. Иллюстрация уютной пиццерии
	_draw_pizzeria_building()

	# 6. Парящий логотип и название пиццерии
	_draw_logo_and_title(font)

	# 7. Кнопки "НАЧАТЬ ИГРУ" и "НАСТРОЙКИ"
	_draw_menu_buttons(font)

	# 8. Модальное окно настроек
	if show_settings:
		_draw_settings_dialog(font)


func _draw_clouds() -> void:
	var cloud_positions: Array[Vector2] = [
		Vector2(fmod(anim_time * 18.0, 1500.0) - 200.0, 90.0),
		Vector2(fmod(anim_time * 12.0 + 500.0, 1500.0) - 200.0, 150.0),
		Vector2(fmod(anim_time * 15.0 + 1000.0, 1500.0) - 200.0, 70.0)
	]
	for c_pos in cloud_positions:
		var c_col: Color = Color(1.0, 1.0, 1.0, 0.85)
		title_control.draw_circle(c_pos, 35.0, c_col)
		title_control.draw_circle(c_pos + Vector2(30, -8), 28.0, c_col)
		title_control.draw_circle(c_pos + Vector2(-30, 4), 26.0, c_col)
		title_control.draw_rect(Rect2(c_pos.x - 35, c_pos.y + 4, 70, 24), c_col)


func _draw_town_silhouettes() -> void:
	var col_bg: Color = Color(0.78, 0.72, 0.82)
	# Домики и шпиль на фоне
	title_control.draw_rect(Rect2(60, 240, 140, 200), col_bg)
	title_control.draw_colored_polygon(PackedVector2Array([Vector2(60, 240), Vector2(130, 180), Vector2(200, 240)]), col_bg)

	title_control.draw_rect(Rect2(210, 260, 120, 180), col_bg)

	title_control.draw_rect(Rect2(960, 230, 160, 210), col_bg)
	title_control.draw_colored_polygon(PackedVector2Array([Vector2(960, 230), Vector2(1040, 160), Vector2(1120, 230)]), col_bg)

	title_control.draw_rect(Rect2(1130, 250, 120, 190), col_bg)


func _draw_cobblestone_street() -> void:
	var sw: float = 1280.0
	# Тротуар и брусчатка
	title_control.draw_rect(Rect2(0, 440, sw, 280), Color(0.82, 0.76, 0.70))
	title_control.draw_line(Vector2(0, 440), Vector2(sw, 440), Color(0.68, 0.62, 0.55), 3.0)

	# Камни брусчатки
	for r in range(4):
		var y: float = 465.0 + float(r) * 65.0
		var offset_x: float = 30.0 if (r % 2 == 1) else 0.0
		for c in range(-1, 22):
			var x: float = offset_x + float(c) * 62.0
			title_control.draw_rect(Rect2(x, y, 54, 32), Color(0.78, 0.72, 0.65))
			title_control.draw_rect(Rect2(x, y, 54, 32), Color(0.70, 0.64, 0.58), false, 1.5)


## Отрисовка культовой мультяшной пиццерии со скриншота пользователя:
## Огромные аппетитные ломтики пиццы на крыше с покачиванием,
## красная арка с 3D надписью "PIZZA", лента "WELCOME",
## большие витринные окна, деревянная дверь с ручкой, клумбы с цветами,
## уютный уличный фонарь и штендер "Food & Drink OPEN"
func _draw_pizzeria_building() -> void:
	var root_pos: Vector2 = Vector2(640, 250)
	var wobble_slow: float = sin(anim_time * 2.2) * 2.5
	var wobble_pizza: float = sin(anim_time * 3.5) * 4.0

	# 1. Задняя зеленая клетчатая панель / тент за крышей
	var roof_cloth: PackedVector2Array = [
		root_pos + Vector2(-190, -40),
		root_pos + Vector2(170, -60),
		root_pos + Vector2(190, 40),
		root_pos + Vector2(-180, 40)
	]
	title_control.draw_colored_polygon(roof_cloth, Color(0.48, 0.62, 0.28))
	for lx in range(-180, 190, 24):
		title_control.draw_line(root_pos + Vector2(float(lx), -45), root_pos + Vector2(float(lx) + 15, 38), Color(0.38, 0.50, 0.22), 2.0)

	# 2. Огромные мультяшные аппетитные ломтики пиццы на крыше (как на референсе!)
	# 2.1. Большой треугольный кусок справа (с пепперони, маслинами и сыром)
	var slice_r_offset: Vector2 = Vector2(0, wobble_pizza * 0.7)
	var p_tri: PackedVector2Array = [
		root_pos + Vector2(60, -170) + slice_r_offset,
		root_pos + Vector2(180, -30) + slice_r_offset,
		root_pos + Vector2(25, -20) + slice_r_offset
	]
	# Золотистая корочка пиццы
	title_control.draw_line(p_tri[0], p_tri[1], Color(0.85, 0.55, 0.28), 16.0)
	title_control.draw_line(p_tri[0], p_tri[1], Color(0.45, 0.25, 0.12), 20.0)
	# Сырная начинка
	title_control.draw_colored_polygon(p_tri, Color(0.98, 0.88, 0.55))
	title_control.draw_polyline(PackedVector2Array([p_tri[0], p_tri[1], p_tri[2], p_tri[0]]), Color(0.45, 0.25, 0.12), 3.5)
	# Топпинги на ломтике (пепперони, оливки, зелень)
	title_control.draw_circle(root_pos + Vector2(95, -80) + slice_r_offset, 14.0, Color(0.88, 0.26, 0.20))
	title_control.draw_circle(root_pos + Vector2(130, -50) + slice_r_offset, 13.0, Color(0.88, 0.26, 0.20))
	title_control.draw_circle(root_pos + Vector2(95, -120) + slice_r_offset, 7.0, Color(0.20, 0.18, 0.22)) # Оливка
	title_control.draw_circle(root_pos + Vector2(65, -60) + slice_r_offset, 8.0, Color(0.20, 0.18, 0.22))

	# 2.2. Второй большой ломтик пиццы по центру/слева
	var slice_l_offset: Vector2 = Vector2(0, -wobble_pizza * 0.5)
	var p_tri_l: PackedVector2Array = [
		root_pos + Vector2(-155, -85) + slice_l_offset,
		root_pos + Vector2(40, -145) + slice_l_offset,
		root_pos + Vector2(-40, 25) + slice_l_offset
	]
	title_control.draw_line(p_tri_l[0], p_tri_l[1], Color(0.85, 0.55, 0.28), 14.0)
	title_control.draw_colored_polygon(p_tri_l, Color(0.98, 0.88, 0.55))
	title_control.draw_polyline(PackedVector2Array([p_tri_l[0], p_tri_l[1], p_tri_l[2], p_tri_l[0]]), Color(0.45, 0.25, 0.12), 3.5)
	title_control.draw_circle(root_pos + Vector2(-75, -45) + slice_l_offset, 15.0, Color(0.88, 0.26, 0.20))
	title_control.draw_circle(root_pos + Vector2(-20, -75) + slice_l_offset, 13.0, Color(0.88, 0.26, 0.20))
	title_control.draw_circle(root_pos + Vector2(-110, -50) + slice_l_offset, 7.0, Color(0.20, 0.18, 0.22))

	# 3. Огромная яркая красная вывеска "PIZZA" в форме плавной дуги (со скриншота!)
	var sign_arc_offset: Vector2 = Vector2(0, wobble_slow)
	var sign_w: float = 380.0
	var sign_h: float = 120.0
	var sign_box: Rect2 = Rect2(root_pos.x - 225, root_pos.y - 180 + sign_arc_offset.y, sign_w, sign_h)
	var sign_style: StyleBoxFlat = StyleBoxFlat.new()
	sign_style.bg_color = Color(0.94, 0.26, 0.16) # Сочный томатно-красный
	sign_style.border_color = Color(0.40, 0.12, 0.08)
	sign_style.set_border_width_all(5)
	sign_style.corner_radius_top_left = 65
	sign_style.corner_radius_top_right = 50
	sign_style.corner_radius_bottom_left = 18
	sign_style.corner_radius_bottom_right = 18
	title_control.draw_style_box(sign_style, sign_box)

	# Объемные буквы "P I Z Z A" в изометрическом наклоне (как на референсе)
	var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
	var letters: Array[String] = ["P", "I", "Z", "Z", "A"]
	var letter_x: float = sign_box.position.x + 35.0
	for l_idx in range(letters.size()):
		var char_pos: Vector2 = Vector2(letter_x + float(l_idx) * 62.0, sign_box.position.y + 75.0)
		# Тень букв
		title_control.draw_string(font, char_pos + Vector2(3, 4), letters[l_idx], HORIZONTAL_ALIGNMENT_LEFT, 50, 52, Color(0.55, 0.15, 0.10))
		# Бежево-сливочные 3D буквы
		title_control.draw_string(font, char_pos, letters[l_idx], HORIZONTAL_ALIGNMENT_LEFT, 50, 52, Color(0.98, 0.94, 0.86))

	# 4. Основной корпус кирпичного здания (терракотовый фасад с кирпичиками)
	var b_x: float = root_pos.x - 200.0
	var b_y: float = root_pos.y - 10.0
	var b_w: float = 400.0
	var b_h: float = 230.0
	var house_style: StyleBoxFlat = StyleBoxFlat.new()
	house_style.bg_color = Color(0.85, 0.44, 0.32) # Теплый кирпично-терракотовый
	house_style.border_color = Color(0.38, 0.20, 0.14)
	house_style.set_border_width_all(4)
	house_style.corner_radius_top_left = 14
	house_style.corner_radius_top_right = 14
	title_control.draw_style_box(house_style, Rect2(b_x, b_y, b_w, b_h))

	# Кирпичная текстура по краям фасада
	for r in range(5):
		var y_brick: float = b_y + 15.0 + float(r) * 38.0
		title_control.draw_rect(Rect2(b_x + 8, y_brick, 22, 14), Color(0.72, 0.32, 0.22))
		title_control.draw_rect(Rect2(b_x + b_w - 30, y_brick, 22, 14), Color(0.72, 0.32, 0.22))

	# 5. Окна-витрины с деревянными переплетами и бликами стекол (со скриншота!)
	var win_l: Rect2 = Rect2(b_x + 35, b_y + 20, 110, 85)
	var win_r: Rect2 = Rect2(b_x + b_w - 145, b_y + 20, 110, 85)
	for w_rect in [win_l, win_r]:
		title_control.draw_rect(w_rect, Color(0.55, 0.72, 0.85)) # Голубое стекло витрины
		title_control.draw_rect(w_rect, Color(0.24, 0.16, 0.14), false, 4.0)
		title_control.draw_line(Vector2(w_rect.position.x, w_rect.position.y + w_rect.size.y * 0.5), Vector2(w_rect.position.x + w_rect.size.x, w_rect.position.y + w_rect.size.y * 0.5), Color(0.24, 0.16, 0.14), 3.0)
		# Блик стекла
		title_control.draw_line(w_rect.position + Vector2(15, 10), w_rect.position + Vector2(40, w_rect.size.y - 10), Color(1, 1, 1, 0.45), 4.0)

	# 6. Входная стеклянная дверь по центру с ручкой
	var door_rect: Rect2 = Rect2(root_pos.x - 48, b_y + 12, 96, 175)
	title_control.draw_rect(door_rect, Color(0.52, 0.68, 0.82))
	title_control.draw_rect(door_rect, Color(0.24, 0.16, 0.14), false, 4.0)
	title_control.draw_line(Vector2(door_rect.position.x, door_rect.position.y + 40), Vector2(door_rect.position.x + door_rect.size.x, door_rect.position.y + 40), Color(0.24, 0.16, 0.14), 3.0)
	# Длинная деревянная ручка двери
	title_control.draw_rect(Rect2(door_rect.position.x + 12, door_rect.position.y + 75, 8, 48), Color(0.35, 0.20, 0.14))

	# 7. Нижний деревянный цоколь с вертикальными рейками
	var base_rect: Rect2 = Rect2(b_x, b_y + 115, b_w, 115)
	title_control.draw_rect(Rect2(b_x, b_y + 115, 155, 115), Color(0.35, 0.18, 0.14))
	title_control.draw_rect(Rect2(b_x + b_w - 155, b_y + 115, 155, 115), Color(0.35, 0.18, 0.14))
	for lx in range(int(b_x + 12), int(b_x + 150), 16):
		title_control.draw_line(Vector2(float(lx), b_y + 115), Vector2(float(lx), b_y + 225), Color(0.25, 0.12, 0.08), 2.0)
	for lx in range(int(b_x + b_w - 145), int(b_x + b_w - 10), 16):
		title_control.draw_line(Vector2(float(lx), b_y + 115), Vector2(float(lx), b_y + 225), Color(0.25, 0.12, 0.08), 2.0)

	# 8. Клумбы с цветами под окнами (белые керамические ящики с цветами)
	var box_l: Rect2 = Rect2(b_x + 25, b_y + 185, 130, 36)
	var box_r: Rect2 = Rect2(b_x + b_w - 155, b_y + 185, 130, 36)
	for fbox in [box_l, box_r]:
		var b_style: StyleBoxFlat = StyleBoxFlat.new()
		b_style.bg_color = Color(0.96, 0.94, 0.90)
		b_style.border_color = Color(0.40, 0.25, 0.18)
		b_style.set_border_width_all(2)
		b_style.set_corner_radius_all(6)
		title_control.draw_style_box(b_style, fbox)
		# Зелень и желто-оранжевые цветочки
		for c_idx in range(5):
			var flower_pos: Vector2 = Vector2(fbox.position.x + 16.0 + float(c_idx) * 24.0, fbox.position.y - 6.0 + sin(anim_time * 4.0 + float(c_idx)) * 2.0)
			title_control.draw_circle(flower_pos + Vector2(0, 3), 6.0, Color(0.32, 0.65, 0.32)) # Листик
			title_control.draw_circle(flower_pos, 5.0, Color(1.0, 0.82, 0.25)) # Бутон
			title_control.draw_circle(flower_pos, 2.0, Color(0.92, 0.40, 0.20))

	# 9. Изогнутая красная лента-козырек "WELCOME" над входом (со скриншота!)
	var ribbon_w: float = 240.0
	var ribbon_h: float = 52.0
	var ribbon_rect: Rect2 = Rect2(root_pos.x - ribbon_w * 0.5, b_y - 25.0 + wobble_slow * 0.5, ribbon_w, ribbon_h)
	var ribbon_style: StyleBoxFlat = StyleBoxFlat.new()
	ribbon_style.bg_color = Color(0.92, 0.28, 0.18)
	ribbon_style.border_color = Color(0.42, 0.14, 0.10)
	ribbon_style.set_border_width_all(3)
	ribbon_style.set_corner_radius_all(14)
	title_control.draw_style_box(ribbon_style, ribbon_rect)

	# Хвостики ленты по бокам
	var ribbon_tail_l: PackedVector2Array = [
		Vector2(ribbon_rect.position.x, ribbon_rect.position.y + 10),
		Vector2(ribbon_rect.position.x - 28, ribbon_rect.position.y + 26),
		Vector2(ribbon_rect.position.x, ribbon_rect.position.y + 44)
	]
	var ribbon_tail_r: PackedVector2Array = [
		Vector2(ribbon_rect.position.x + ribbon_rect.size.x, ribbon_rect.position.y + 10),
		Vector2(ribbon_rect.position.x + ribbon_rect.size.x + 28, ribbon_rect.position.y + 26),
		Vector2(ribbon_rect.position.x + ribbon_rect.size.x, ribbon_rect.position.y + 44)
	]
	title_control.draw_colored_polygon(ribbon_tail_l, Color(0.72, 0.20, 0.14))
	title_control.draw_colored_polygon(ribbon_tail_r, Color(0.72, 0.20, 0.14))
	title_control.draw_string(font, Vector2(ribbon_rect.position.x, ribbon_rect.position.y + 36), "WELCOME", HORIZONTAL_ALIGNMENT_CENTER, ribbon_rect.size.x, 24, Color(1.0, 0.95, 0.88))

	# 10. Штендер / меловая доска меню слева: "Food & Drink OPEN ➔" (со скриншота!)
	var sign_stand_pos: Vector2 = Vector2(b_x - 70, b_y + 70)
	var board_style: StyleBoxFlat = StyleBoxFlat.new()
	board_style.bg_color = Color(0.38, 0.20, 0.14) # Деревянная рамка
	board_style.set_corner_radius_all(8)
	title_control.draw_style_box(board_style, Rect2(sign_stand_pos.x, sign_stand_pos.y, 65, 115))
	# Черное поле доски
	title_control.draw_rect(Rect2(sign_stand_pos.x + 6, sign_stand_pos.y + 8, 53, 90), Color(0.18, 0.18, 0.20))
	title_control.draw_string(font, Vector2(sign_stand_pos.x + 6, sign_stand_pos.y + 28), "Food &", HORIZONTAL_ALIGNMENT_CENTER, 53, 11, Color(1.0, 0.85, 0.3))
	title_control.draw_string(font, Vector2(sign_stand_pos.x + 6, sign_stand_pos.y + 44), "Drink", HORIZONTAL_ALIGNMENT_CENTER, 53, 11, Color(1.0, 0.85, 0.3))
	title_control.draw_string(font, Vector2(sign_stand_pos.x + 6, sign_stand_pos.y + 64), "➔", HORIZONTAL_ALIGNMENT_CENTER, 53, 16, Color(0.40, 0.85, 0.45))
	title_control.draw_string(font, Vector2(sign_stand_pos.x + 6, sign_stand_pos.y + 84), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, 53, 12, Color(0.95, 0.88, 0.85))

	# 11. Уличный фонарь справа со стеклянным плафоном (со скриншота!)
	var lantern_x: float = b_x + b_w + 55.0
	var lantern_base_y: float = b_y + 225.0
	# Столб фонаря
	title_control.draw_line(Vector2(lantern_x, lantern_base_y), Vector2(lantern_x, b_y + 10), Color(0.30, 0.25, 0.35), 6.0)
	title_control.draw_circle(Vector2(lantern_x, lantern_base_y), 16.0, Color(0.30, 0.25, 0.35))
	# Плафон фонаря с теплым мерцающим светом
	var lamp_y: float = b_y + 10.0
	var lamp_pulse: float = 0.85 + 0.15 * sin(anim_time * 5.0)
	title_control.draw_circle(Vector2(lantern_x, lamp_y - 20), 28.0, Color(1.0, 0.95, 0.65, 0.35 * lamp_pulse))
	title_control.draw_rect(Rect2(lantern_x - 12, lamp_y - 36, 24, 34), Color(1.0, 0.95, 0.70, lamp_pulse))
	title_control.draw_rect(Rect2(lantern_x - 12, lamp_y - 36, 24, 34), Color(0.30, 0.25, 0.35), false, 3.0)
	title_control.draw_rect(Rect2(lantern_x - 15, lamp_y - 42, 30, 8), Color(0.30, 0.25, 0.35))


func _draw_lantern(pos: Vector2) -> void:
	# Светильник
	title_control.draw_circle(pos, 22.0, Color(1.0, 0.95, 0.6, 0.4))
	title_control.draw_circle(pos, 12.0, Color(1.0, 0.9, 0.5))
	title_control.draw_rect(Rect2(pos.x - 7, pos.y - 12, 14, 24), Color(0.3, 0.25, 0.2), false, 2.0)
	title_control.draw_line(pos + Vector2(0, -12), pos + Vector2(0, -22), Color(0.3, 0.25, 0.2), 3.0)


func _draw_logo_and_title(_font: Font) -> void:
	# Вывеска пиццерии теперь органично встроена в арку крыши здания ("PIZZA" и ленту "WELCOME")
	pass


func _draw_menu_buttons(font: Font) -> void:
	# 1. Кнопка "НАЧАТЬ ИГРУ" (Start Game)
	var pulse: float = 1.0 + 0.03 * sin(anim_time * 4.0)
	var btn_col: Color = Color(0.25, 0.75, 0.38) if hovered_button != "start" else Color(0.32, 0.85, 0.45)
	title_control.draw_rect(start_button_rect, btn_col)
	title_control.draw_rect(start_button_rect, Color.WHITE, false, 3.0)
	title_control.draw_string(font, Vector2(start_button_rect.position.x, start_button_rect.position.y + 41), "▶ НАЧАТЬ ИГРУ", HORIZONTAL_ALIGNMENT_CENTER, start_button_rect.size.x, 24, Color.WHITE)

	# 2. Кнопка "НАСТРОЙКИ" (Settings)
	var set_col: Color = Color(0.85, 0.55, 0.25) if hovered_button != "settings" else Color(0.95, 0.65, 0.32)
	title_control.draw_rect(settings_button_rect, set_col)
	title_control.draw_rect(settings_button_rect, Color.WHITE, false, 2.5)
	title_control.draw_string(font, Vector2(settings_button_rect.position.x, settings_button_rect.position.y + 31), "⚙ НАСТРОЙКИ", HORIZONTAL_ALIGNMENT_CENTER, settings_button_rect.size.x, 17, Color.WHITE)


func _draw_settings_dialog(font: Font) -> void:
	# Затемнение
	title_control.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6))

	# Карточка настроек
	title_control.draw_rect(settings_rect, Color(0.20, 0.22, 0.28))
	title_control.draw_rect(settings_rect, Color(1.0, 0.85, 0.3), false, 3.5)

	title_control.draw_string(font, Vector2(settings_rect.position.x, settings_rect.position.y + 42), "⚙ НАСТРОЙКИ", HORIZONTAL_ALIGNMENT_CENTER, settings_rect.size.x, 22, Color.WHITE)

	# Звуки
	var s_txt: String = "Звуковые эффекты: %s" % ("ВКЛ" if (GameManager and GameManager.sound_enabled) else "ВЫКЛ")
	title_control.draw_rect(btn_sound_rect, Color(0.30, 0.34, 0.42))
	title_control.draw_string(font, Vector2(btn_sound_rect.position.x, btn_sound_rect.position.y + 28), s_txt, HORIZONTAL_ALIGNMENT_CENTER, btn_sound_rect.size.x, 16, Color.WHITE)

	# Музыка
	var m_txt: String = "Фоновая музыка: %s" % ("ВКЛ" if (GameManager and GameManager.music_enabled) else "ВЫКЛ")
	title_control.draw_rect(btn_music_rect, Color(0.30, 0.34, 0.42))
	title_control.draw_string(font, Vector2(btn_music_rect.position.x, btn_music_rect.position.y + 28), m_txt, HORIZONTAL_ALIGNMENT_CENTER, btn_music_rect.size.x, 16, Color.WHITE)

	# Сброс прогресса
	title_control.draw_rect(btn_reset_rect, Color(0.68, 0.25, 0.25))
	title_control.draw_string(font, Vector2(btn_reset_rect.position.x, btn_reset_rect.position.y + 28), "Сбросить сохранение", HORIZONTAL_ALIGNMENT_CENTER, btn_reset_rect.size.x, 16, Color.WHITE)

	# Закрыть
	title_control.draw_rect(btn_close_settings_rect, Color(0.25, 0.65, 0.35))
	title_control.draw_string(font, Vector2(btn_close_settings_rect.position.x, btn_close_settings_rect.position.y + 28), "Готово", HORIZONTAL_ALIGNMENT_CENTER, btn_close_settings_rect.size.x, 16, Color.WHITE)


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var pos: Vector2 = event.position
		var old: String = hovered_button
		hovered_button = ""

		if not show_settings:
			if start_button_rect.has_point(pos):
				hovered_button = "start"
			elif settings_button_rect.has_point(pos):
				hovered_button = "settings"
		if old != hovered_button:
			title_control.queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var pos: Vector2 = event.position

		if show_settings:
			if btn_sound_rect.has_point(pos):
				if GameManager:
					GameManager.sound_enabled = not GameManager.sound_enabled
				title_control.queue_redraw()
			elif btn_music_rect.has_point(pos):
				if GameManager:
					GameManager.music_enabled = not GameManager.music_enabled
				title_control.queue_redraw()
			elif btn_reset_rect.has_point(pos):
				if GameManager:
					GameManager.start_new_game_sequence()
				show_settings = false
				visible = false
			elif btn_close_settings_rect.has_point(pos):
				show_settings = false
				title_control.queue_redraw()
			return

		if start_button_rect.has_point(pos):
			visible = false
			start_game_clicked.emit()
			if GameManager:
				GameManager.start_new_game_sequence()
		elif settings_button_rect.has_point(pos):
			show_settings = true
			title_control.queue_redraw()

