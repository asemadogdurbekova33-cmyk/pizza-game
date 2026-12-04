class_name TutorialOverlay
extends CanvasLayer

## TutorialOverlay — Интерактивный гид по шагам приготовления первой пиццы.
## Показывает анимированные указатели, стрелки и текстовые подсказки на каждом этапе.

var overlay_control: Control = null
var anim_time: float = 0.0


func _ready() -> void:
	layer = 28
	visible = false

	overlay_control = Control.new()
	overlay_control.name = "OverlayControl"
	overlay_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_control.draw.connect(_on_draw_overlay)
	add_child(overlay_control)

	if GameManager:
		GameManager.tutorial_step_changed.connect(_on_step_changed)
		GameManager.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	if visible:
		anim_time += delta
		overlay_control.queue_redraw()


func _on_step_changed(_step: int) -> void:
	_update_visibility()


func _on_state_changed(_old_s: int, new_s: int) -> void:
	_update_visibility()


func _update_visibility() -> void:
	var is_in_kitchen: bool = (GameManager and GameManager.state == GameManager.State.PIZZA_PREP)
	var is_active: bool = (GameManager and GameManager.is_tutorial_active)
	visible = is_in_kitchen and is_active
	if visible:
		overlay_control.queue_redraw()


func _on_draw_overlay() -> void:
	if not GameManager or not GameManager.is_tutorial_active:
		return

	var font: Font = ThemeDB.fallback_font
	var step: int = GameManager.tutorial_step
	var bounce: float = sin(anim_time * 6.0) * 8.0

	# Верхняя плашка текущего обучающего шага
	var banner_rect: Rect2 = Rect2(300, 15, 680, 52)
	overlay_control.draw_rect(banner_rect, Color(0.18, 0.20, 0.28, 0.95))
	overlay_control.draw_rect(banner_rect, Color(1.0, 0.85, 0.25), false, 2.5)

	var title: String = ""
	var desc: String = ""
	var target_arrow_pos: Vector2 = Vector2.ZERO

	match step:
		1:
			title = "ШАГ 1: ТЕСТО"
			desc = "Нажмите на шарик белого теста, чтобы раскатать основу"
			target_arrow_pos = Vector2(145, 215 + bounce)
		2:
			title = "ШАГ 2: ТОМАТНЫЙ СОУС"
			desc = "Выберите соус и распределите его по пицце круговыми движениями"
			target_arrow_pos = Vector2(370, 215 + bounce)
		3:
			title = "ШАГ 3: СЫР МОЦАРЕЛЛА"
			desc = "Посыпьте пиццу нежным сыром моцарелла"
			target_arrow_pos = Vector2(485, 215 + bounce)
		4:
			title = "ШАГ 4: ВЫПЕКАНИЕ В ПЕЧИ"
			desc = "Нажмите 'В печь ➔', чтобы запечь сырную пиццу"
			target_arrow_pos = Vector2(380, 620 + bounce)
		5:
			title = "ШАГ 5: НАРЕЗКА НА 6 КУСКОВ"
			desc = "Проведите 3 линии ножом через центр (ровно на 6 кусочков)"
			target_arrow_pos = Vector2(980, 310 + bounce)
		6:
			title = "ШАГ 6: УПАКОВКА В КОРОБКУ"
			desc = "Нажмите 'В коробку' и закройте крышку"
			target_arrow_pos = Vector2(915, 620 + bounce)
		7:
			title = "ШАГ 7: ЗАКАЗ ГОТОВ!"
			desc = "Нажмите 'В зал ➔', чтобы подать готовую пиццу клиенту!"
			target_arrow_pos = Vector2(60, 45 + bounce)

	overlay_control.draw_string(font, Vector2(banner_rect.position.x, banner_rect.position.y + 24), title, HORIZONTAL_ALIGNMENT_CENTER, banner_rect.size.x, 15, Color(1.0, 0.85, 0.25))
	overlay_control.draw_string(font, Vector2(banner_rect.position.x, banner_rect.position.y + 43), desc, HORIZONTAL_ALIGNMENT_CENTER, banner_rect.size.x, 14, Color.WHITE)

	# Анимированная стрелка-указатель к текущему элементу
	if target_arrow_pos != Vector2.ZERO:
		_draw_pointer_arrow(target_arrow_pos, step)


func _draw_pointer_arrow(pos: Vector2, step: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var arrow_char: String = "⬇️"
	if step == 4 or step == 6:
		arrow_char = "⬇️"
	elif step == 7:
		arrow_char = "⬅️"
	overlay_control.draw_string(font, pos, arrow_char, HORIZONTAL_ALIGNMENT_CENTER, 30, 32, Color.WHITE)

