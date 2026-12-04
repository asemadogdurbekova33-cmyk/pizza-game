class_name NewsBroadcast
extends CanvasLayer

## NewsBroadcast — Телевыпуск новостей Pizza News Network (PNN).
## Показывается в конце каждого рабочего дня в стиле новостей Good Pizza, Great Pizza.
## Включает телестудию, забавного ведущего, бегущую строку и свежие новости города.

signal news_finished()

var anim_timer: float = 0.0
var headline_text: String = ""
var report_text: String = ""
var reporter_name: String = "Оливер Корж"

# Область кнопки перехода к финансовому отчету
var continue_button_rect: Rect2 = Rect2(460, 630, 360, 56)
var is_hover_continue: bool = false

# Тексты новостей по дням
const DAILY_NEWS: Array[Dictionary] = [
	{
		"headline": "ГРОМКОЕ ОТКРЫТИЕ ПИЦЦЕРИИ В ГОРОДЕ!",
		"text": "Экстренный репортаж PNN! Сегодня на центральной улице открылась новая пиццерия. Горожане выстраиваются в очереди за свежей колбасой и расплавленным сыром на ароматном тесте. Городские гурманы ликуют!",
		"ticker": "АКЦИИ СЫРА +12% • МЯСНИКИ РАБОТАЮТ В ДВЕ СМЕНЫ • ЖИТЕЛИ ТРЕБУЮТ БОЛЬШЕ СОУСА •"
	},
	{
		"headline": "БУМ НА ПШЕНИЧНОЕ ТЕСТО: ТРЕНД ГОДА!",
		"text": "Диетологи бьют тревогу, а любители пиццы в восторге! Новое темное пшеничное тесто покоряет сердца горожан. Местные власти уже подумывают объявить пиццу национальным достоянием.",
		"ticker": "ПШЕНИЧНЫЕ ПОЛЯ РАСШИРЯЮТСЯ • ПОМИДОРЫ ДЛЯ СОУСА В ДЕФИЦИТЕ • КОЛБАСА СТАЛА СИМВОЛОМ УСПЕХА •"
	},
	{
		"headline": "РЕМОНТ И УЮТ: ГОРОЖАНЕ В ВОСТОРГЕ!",
		"text": "Архитектурное бюро признало: пиццерии с кирпичными стенами и уютными скатертями дарят посетителям ощущение дома. Эксперты советуют вкладывать чаевые в обновление зала и покупку новых начинок!",
		"ticker": "КЛИЕНТЫ ОСТАВЛЯЮТ ЩЕДРЫЕ ЧАЕВЫЕ • СКОРО В ПРОДАЖЕ НОВЫЕ ТОППИНГИ • СОРЕВНОВАНИЕ ПЕЧЕЙ НАБИРАЕТ ОБОРОТЫ •"
	},
	{
		"headline": "СЕКРЕТ ИДЕАЛЬНОЙ ПЕППЕРОНИ РАСКРЫТ!",
		"text": "Ученые подсчитали: ровно 18 ломтиков колбасы на горячем сыре вызывают выброс эндорфинов! Пиццмейкеры, не жалейте начинки — клиенты замечают каждый кусочек!",
		"ticker": "ХРУСТЯЩАЯ КОРОЧКА СПАСАЕТ ОТ ПЛОХОГО НАСТРОЕНИЯ • ЛУК И ГРИБЫ ВСПЛЫВАЮТ В ОПРОСАХ •"
	}
]

var broadcast_control: Control = null


func _ready() -> void:
	visible = false
	layer = 22

	broadcast_control = Control.new()
	broadcast_control.name = "BroadcastControl"
	broadcast_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	broadcast_control.mouse_filter = Control.MOUSE_FILTER_STOP
	broadcast_control.draw.connect(_on_draw_broadcast)
	broadcast_control.gui_input.connect(_on_gui_input)
	add_child(broadcast_control)


func _process(delta: float) -> void:
	if visible:
		anim_timer += delta
		broadcast_control.queue_redraw()


func show_news(day_number: int) -> void:
	visible = true
	anim_timer = 0.0

	var idx: int = (day_number - 1) % DAILY_NEWS.size()
	var news_data: Dictionary = DAILY_NEWS[idx]
	headline_text = news_data.get("headline", "PNN: НОВОСТИ ПИЦЦЕРИЙ")
	report_text = news_data.get("text", "")

	broadcast_control.queue_redraw()


func hide_news() -> void:
	visible = false


func _on_draw_broadcast() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = ThemeDB.fallback_font

	# 1. Фон студии новостей (темно-синий градиент)
	broadcast_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.08, 0.12, 0.22))

	# Стилизованная декорация студии: земной шар с пиццей и лучи
	var studio_center: Vector2 = Vector2(640, 240)
	broadcast_control.draw_circle(studio_center, 180.0, Color(0.12, 0.18, 0.32))
	# Лучи
	for i in range(12):
		var ang: float = float(i) * (TAU / 12.0) + anim_timer * 0.15
		var p1: Vector2 = studio_center + Vector2(cos(ang), sin(ang)) * 140.0
		var p2: Vector2 = studio_center + Vector2(cos(ang), sin(ang)) * 260.0
		broadcast_control.draw_line(p1, p2, Color(0.18, 0.26, 0.44, 0.4), 3.0)

	# Большой логотип PNN сзади
	var logo_rect: Rect2 = Rect2(440, 50, 400, 60)
	broadcast_control.draw_rect(logo_rect, Color(0.85, 0.18, 0.18))
	broadcast_control.draw_rect(logo_rect, Color(1.0, 0.85, 0.2), false, 3.0)
	broadcast_control.draw_string(font, Vector2(440, 95), "PNN • PIZZA NEWS NETWORK", HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Color.WHITE)

	# 2. Ведущий новостей (Оливер Корж) за столом
	_draw_anchor(Vector2(640, 360))

	# 3. Стол ведущего с микрофоном
	var desk_rect: Rect2 = Rect2(300, 410, 680, 70)
	broadcast_control.draw_rect(desk_rect, Color(0.15, 0.18, 0.25))
	broadcast_control.draw_rect(desk_rect, Color(0.25, 0.32, 0.45), false, 2.0)
	# Микрофон на стойке
	broadcast_control.draw_line(Vector2(520, 420), Vector2(520, 385), Color(0.4, 0.45, 0.5), 4.0)
	broadcast_control.draw_circle(Vector2(520, 380), 8.0, Color(0.2, 0.2, 0.2))

	# 4. Телевизионная плашка заголовка (BREAKING NEWS)
	var break_bar: Rect2 = Rect2(80, 445, 1120, 38)
	broadcast_control.draw_rect(break_bar, Color(0.88, 0.12, 0.12))
	var blink: float = 0.7 + 0.3 * sin(anim_timer * 6.0)
	broadcast_control.draw_string(font, Vector2(100, 471), "● СРОЧНЫЙ ВЫПУСК PNN: %s" % headline_text, HORIZONTAL_ALIGNMENT_LEFT, 1080, 19, Color(1.0, 1.0, 0.8, blink))

	# 5. Текст новости с полноценным автоматическим многострочным переносом (Word Wrap)
	var text_box: Rect2 = Rect2(80, 488, 1120, 130)
	broadcast_control.draw_rect(text_box, Color(0.06, 0.08, 0.14, 0.95))
	broadcast_control.draw_rect(text_box, Color(0.3, 0.4, 0.6), false, 2.5)

	# Многострочный вывод без обрезания: разбиваем текст по строкам под ширину плашки
	var max_w: float = 1070.0
	var words: PackedStringArray = report_text.split(" ")
	var current_line: String = ""
	var line_y: float = text_box.position.y + 32.0
	var line_spacing: float = 27.0

	for word in words:
		var test_line: String = word if current_line == "" else (current_line + " " + word)
		var test_w: float = font.get_string_size(test_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		if test_w > max_w and current_line != "":
			broadcast_control.draw_string(font, Vector2(text_box.position.x + 25, line_y), current_line, HORIZONTAL_ALIGNMENT_LEFT, int(max_w), 17, Color(0.96, 0.96, 0.96))
			line_y += line_spacing
			current_line = word
		else:
			current_line = test_line

	if current_line != "":
		broadcast_control.draw_string(font, Vector2(text_box.position.x + 25, line_y), current_line, HORIZONTAL_ALIGNMENT_LEFT, int(max_w), 17, Color(0.96, 0.96, 0.96))

	# 6. Кнопка "Перейти к отчету дня"
	var btn_col: Color = Color(0.2, 0.65, 0.35) if not is_hover_continue else Color(0.28, 0.8, 0.42)
	broadcast_control.draw_rect(continue_button_rect, btn_col)
	broadcast_control.draw_rect(continue_button_rect, Color.WHITE, false, 2.5)
	broadcast_control.draw_string(font, Vector2(continue_button_rect.position.x, continue_button_rect.position.y + 36), "Финансовый отчет дня ➔", HORIZONTAL_ALIGNMENT_CENTER, continue_button_rect.size.x, 18, Color.WHITE)


## Отрисовка забавного ведущего
func _draw_anchor(pos: Vector2) -> void:
	# Пиджак ведущего
	var body_col: Color = Color(0.2, 0.25, 0.4)
	broadcast_control.draw_rect(Rect2(pos.x - 70, pos.y - 40, 140, 100), body_col)
	# Рубашка и галстук
	broadcast_control.draw_colored_polygon(
		PackedVector2Array([Vector2(pos.x - 20, pos.y - 40), Vector2(pos.x + 20, pos.y - 40), Vector2(pos.x, pos.y - 10)]),
		Color.WHITE
	)
	# Красный галстук
	broadcast_control.draw_colored_polygon(
		PackedVector2Array([Vector2(pos.x - 7, pos.y - 30), Vector2(pos.x + 7, pos.y - 30), Vector2(pos.x + 10, pos.y + 30), Vector2(pos.x, pos.y + 45), Vector2(pos.x - 10, pos.y + 30)]),
		Color(0.85, 0.2, 0.2)
	)

	# Голова
	var head_pos: Vector2 = pos + Vector2(0, -95)
	broadcast_control.draw_circle(head_pos, 38.0, Color(0.98, 0.82, 0.68))
	# Волосы
	broadcast_control.draw_circle(head_pos + Vector2(0, -22), 34.0, Color(0.35, 0.22, 0.15))

	# Глаза с морганием
	var is_blinking: bool = fmod(anim_timer, 4.0) > 3.85
	if is_blinking:
		broadcast_control.draw_line(head_pos + Vector2(-18, -4), head_pos + Vector2(-6, -4), Color(0.2, 0.2, 0.2), 3.0)
		broadcast_control.draw_line(head_pos + Vector2(6, -4), head_pos + Vector2(18, -4), Color(0.2, 0.2, 0.2), 3.0)
	else:
		broadcast_control.draw_circle(head_pos + Vector2(-12, -4), 5.0, Color(0.2, 0.2, 0.2))
		broadcast_control.draw_circle(head_pos + Vector2(12, -4), 5.0, Color(0.2, 0.2, 0.2))
		broadcast_control.draw_circle(head_pos + Vector2(-10, -6), 2.0, Color.WHITE)
		broadcast_control.draw_circle(head_pos + Vector2(14, -6), 2.0, Color.WHITE)

	# Улыбка ведущего, шевелящаяся при разговоре
	var mouth_open: float = 3.0 + 3.0 * sin(anim_timer * 12.0)
	broadcast_control.draw_arc(head_pos + Vector2(0, 16), 12.0, 0.2, PI - 0.2, 12, Color(0.4, 0.15, 0.15), mouth_open)


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var was_hover: bool = is_hover_continue
		is_hover_continue = continue_button_rect.has_point(event.position)
		if was_hover != is_hover_continue:
			broadcast_control.queue_redraw()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if continue_button_rect.has_point(event.position):
			hide_news()
			news_finished.emit()
			if GameManager:
				GameManager.change_state(GameManager.State.DAY_REPORT)

