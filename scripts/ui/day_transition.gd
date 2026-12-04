class_name DayTransition
extends CanvasLayer

## DayTransition — Заставка начала дня (солнечные лучи, анимация колокольчика двери, "ДЕНЬ 1").

signal transition_completed()

var transition_control: Control = null
var anim_time: float = 0.0
var duration: float = 2.4
var day_num: int = 1


func _ready() -> void:
	layer = 32
	visible = false

	transition_control = Control.new()
	transition_control.name = "TransitionControl"
	transition_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_control.mouse_filter = Control.MOUSE_FILTER_STOP
	transition_control.draw.connect(_on_draw_transition)
	transition_control.gui_input.connect(_on_gui_input)
	add_child(transition_control)


func play_day_transition(day_number: int = 1) -> void:
	day_num = day_number
	anim_time = 0.0
	visible = true


func _process(delta: float) -> void:
	if visible:
		anim_time += delta
		transition_control.queue_redraw()

		if anim_time >= duration:
			_finish_transition()


func _finish_transition() -> void:
	visible = false
	transition_completed.emit()
	if GameManager:
		GameManager.start_day()


func _on_draw_transition() -> void:
	var sw: float = 1280.0
	var sh: float = 720.0
	var font: Font = ThemeDB.fallback_font

	# Прозрачность появления и затухания
	var alpha: float = 1.0
	if anim_time < 0.4:
		alpha = anim_time / 0.4
	elif anim_time > (duration - 0.5):
		alpha = clampf((duration - anim_time) / 0.5, 0.0, 1.0)

	# Теплый золотистый фон
	transition_control.draw_rect(Rect2(0, 0, sw, sh), Color(0.98, 0.88, 0.65, alpha))

	# Вращающиеся солнечные лучи
	var center: Vector2 = Vector2(640, 360)
	for i in range(16):
		var ang: float = float(i) * (TAU / 16.0) + anim_time * 0.2
		var p1: Vector2 = center + Vector2(cos(ang), sin(ang)) * 60.0
		var p2: Vector2 = center + Vector2(cos(ang + 0.15), sin(ang + 0.15)) * 900.0
		var p3: Vector2 = center + Vector2(cos(ang - 0.15), sin(ang - 0.15)) * 900.0
		transition_control.draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color(1.0, 0.96, 0.80, 0.35 * alpha))

	# Золотой дверной колокольчик сверху
	var bell_swing: float = sin(anim_time * 12.0) * exp(-anim_time * 1.5) * 18.0
	var bell_pos: Vector2 = Vector2(640, 190)
	transition_control.draw_circle(bell_pos + Vector2(bell_swing, 0), 28.0, Color(1.0, 0.82, 0.25, alpha))
	transition_control.draw_circle(bell_pos + Vector2(bell_swing, 0), 28.0, Color(0.85, 0.65, 0.15, alpha), false, 3.0)
	transition_control.draw_line(Vector2(640, 130), bell_pos + Vector2(bell_swing, 0), Color(0.65, 0.45, 0.15, alpha), 4.0)

	# Центральный баннер "ДЕНЬ 1"
	var banner_rect: Rect2 = Rect2(360, 270, 560, 150)
	transition_control.draw_rect(banner_rect, Color(0.98, 0.96, 0.90, alpha))
	transition_control.draw_rect(banner_rect, Color(0.85, 0.40, 0.25, alpha), false, 5.0)
	transition_control.draw_rect(Rect2(banner_rect.position + Vector2(6, 6), banner_rect.size - Vector2(12, 12)), Color(1.0, 0.85, 0.3, alpha), false, 2.5)

	# Надписи
	transition_control.draw_string(font, Vector2(360, 340), "☀️  ДЕНЬ %d  ☀️" % day_num, HORIZONTAL_ALIGNMENT_CENTER, 560, 38, Color(0.85, 0.30, 0.18, alpha))
	transition_control.draw_string(font, Vector2(360, 390), "Первый рабочий день • Начало пути", HORIZONTAL_ALIGNMENT_CENTER, 560, 18, Color(0.35, 0.25, 0.20, alpha))

	# Подсказка
	transition_control.draw_string(font, Vector2(360, 480), "Нажмите, чтобы открыть пиццерию...", HORIZONTAL_ALIGNMENT_CENTER, 560, 15, Color(0.5, 0.4, 0.3, alpha * 0.8))


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_finish_transition()

