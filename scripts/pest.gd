class_name Pest
extends Node2D

## Pest (Вредитель: мышь или жук)
## Случайное событие: пробегает по краю стола.
## Игроку нужно быстро кликнуть по вредителю, чтобы прогнать его,
## пока клиент не заметил антисанитарию и не снизил чаевые.

enum PestType { MOUSE, BEETLE }
enum MouseCarry { NOTHING, CHEESE, SAUSAGE, MUSHROOM, COIN }
enum PestState { IDLE, RUNNING, FLEEING, RESOLVED }

var current_state: PestState = PestState.IDLE
var pest_type: PestType = PestType.MOUSE
var mouse_carry: MouseCarry = MouseCarry.NOTHING

# Параметры перемещения
var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2.ZERO
var current_pos: Vector2 = Vector2.ZERO
var move_progress: float = 0.0
var move_duration: float = 4.8 # Время на пересечение стола
var move_dir: float = 1.0     # 1: слева направо, -1: справа налево

# Таймер появления
var spawn_cooldown: float = 35.0 # Время между попытками появления
var min_cooldown: float = 30.0
var max_cooldown: float = 55.0

# Анимация и эффекты
var anim_time: float = 0.0
var flee_progress: float = 0.0
var feedback_text: String = ""
var feedback_timer: float = 0.0
var feedback_pos: Vector2 = Vector2.ZERO
var feedback_color: Color = Color.WHITE

# Размер хитбокса для удобного клика по полу
const HITBOX_RADIUS: float = 48.0


func _ready() -> void:
	# Первое появление через 25-35 секунд после старта
	spawn_cooldown = randf_range(25.0, 35.0)
	current_state = PestState.IDLE
	visible = false


func _process(delta: float) -> void:
	anim_time += delta

	# Таймер плавающего сообщения
	if feedback_timer > 0.0:
		feedback_timer = maxf(0.0, feedback_timer - delta)
		feedback_pos.y -= delta * 25.0
		queue_redraw()

	match current_state:
		PestState.IDLE:
			visible = false
			_check_spawn(delta)

		PestState.RUNNING:
			visible = true
			move_progress += delta / move_duration
			if move_progress >= 1.0:
				_on_escaped_unnoticed_fail()
			else:
				current_pos = start_pos.lerp(end_pos, move_progress)
				position = current_pos
				queue_redraw()

		PestState.FLEEING:
			visible = true
			flee_progress += delta * 4.0
			# Молниеносный спринт в сторону побега
			current_pos += Vector2(move_dir * delta * 700.0, -sin(flee_progress * PI) * 80.0 * delta)
			position = current_pos
			if flee_progress >= 1.0:
				current_state = PestState.IDLE
				visible = false
				spawn_cooldown = randf_range(min_cooldown, max_cooldown)
			queue_redraw()


func _check_spawn(delta: float) -> void:
	if GameManager == null:
		return

	# Вредитель не появляется во время обучения или меню
	if GameManager.is_tutorial_active:
		return
	if GameManager.state not in [GameManager.State.CUSTOMER_ORDER, GameManager.State.PIZZA_PREP, GameManager.State.OVEN_BAKING, GameManager.State.PIZZA_CUTTING]:
		return

	spawn_cooldown -= delta
	if spawn_cooldown <= 0.0:
		spawn_pest()


## Заспавнить вредителя на активном экране (Зал или Кухня)
func spawn_pest() -> void:
	current_state = PestState.RUNNING
	move_progress = 0.0
	flee_progress = 0.0
	pest_type = PestType.MOUSE if randf() > 0.3 else PestType.BEETLE

	# Случайная вещь, которую тащит мышь (сыр, колбаска, грибочек или монетка)
	if pest_type == PestType.MOUSE:
		var c_roll: float = randf()
		if c_roll < 0.28:
			mouse_carry = MouseCarry.CHEESE
		elif c_roll < 0.54:
			mouse_carry = MouseCarry.SAUSAGE
		elif c_roll < 0.76:
			mouse_carry = MouseCarry.MUSHROOM
		elif c_roll < 0.90:
			mouse_carry = MouseCarry.COIN
		else:
			mouse_carry = MouseCarry.NOTHING
	else:
		mouse_carry = MouseCarry.NOTHING

	# Случайное направление движения
	var go_left_to_right: bool = randf() > 0.5
	move_dir = 1.0 if go_left_to_right else -1.0

	# Определяем, на каком экране сейчас игрок
	var main_node = get_parent()
	var in_kitchen: bool = false
	if main_node and "is_in_kitchen" in main_node:
		in_kitchen = main_node.is_in_kitchen

	if in_kitchen:
		# На кухонном полу (внизу экрана под столами, y ≈ 680..695) или вдоль нижнего плинтуса
		var y_floor: float = 688.0
		if go_left_to_right:
			start_pos = Vector2(1290, y_floor)
			end_pos = Vector2(2550, y_floor)
		else:
			start_pos = Vector2(2550, y_floor)
			end_pos = Vector2(1290, y_floor)
	else:
		# В зале: пробегает либо прямо по полу вдоль стойки кассы (y ≈ 685..695), либо по плинтусу стойки
		var y_hall: float = 688.0
		if go_left_to_right:
			start_pos = Vector2(10, y_hall)
			end_pos = Vector2(1270, y_hall)
		else:
			start_pos = Vector2(1270, y_hall)
			end_pos = Vector2(10, y_hall)

	current_pos = start_pos
	position = current_pos
	visible = true

	if GameManager:
		GameManager.pest_appeared.emit(int(pest_type))

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if current_state != PestState.RUNNING:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var click_pos: Vector2 = get_global_mouse_position()
		if click_pos.distance_to(global_position) <= HITBOX_RADIUS + 12.0:
			_on_clicked()
			get_viewport().set_input_as_handled()


## Игрок вовремя кликнул по вредителю!
func _on_clicked() -> void:
	current_state = PestState.FLEEING
	flee_progress = 0.0

	var label_text: String = "ШУХ! Мышь прогнана! 🐭💨" if pest_type == PestType.MOUSE else "ШУХ! Жук убежал! 🪲💨"
	_show_feedback(label_text, Color(0.35, 0.88, 0.40))

	if GameManager:
		GameManager.on_pest_caught()
		GameManager.play_sfx("dough_slap")


## Вредитель успел пробежать по полу — скрылся в норке (клиент не замечает мышь на полу)
func _on_escaped_unnoticed_fail() -> void:
	current_state = PestState.IDLE
	visible = false
	spawn_cooldown = randf_range(min_cooldown, max_cooldown)

	if GameManager:
		GameManager.on_pest_caught() # Клиент не замечает мышь, штраф не накладывается


func _show_feedback(text: String, col: Color) -> void:
	feedback_text = text
	feedback_timer = 2.8
	feedback_pos = global_position + Vector2(0, -45)
	feedback_color = col
	queue_redraw()


func _draw() -> void:
	# 1. Отрисовка плавающего уведомления
	if feedback_timer > 0.0 and not feedback_text.is_empty():
		var font: Font = GameManager.get_main_font() if GameManager else ThemeDB.fallback_font
		var rel_fb: Vector2 = to_local(feedback_pos)
		var box_w: float = 380.0
		var box_rect: Rect2 = Rect2(rel_fb.x - box_w * 0.5, rel_fb.y - 18, box_w, 36)

		var bg_style: StyleBoxFlat = StyleBoxFlat.new()
		bg_style.bg_color = Color(0.12, 0.14, 0.18, 0.92)
		bg_style.border_color = feedback_color
		bg_style.set_border_width_all(2)
		bg_style.set_corner_radius_all(10)
		draw_style_box(bg_style, box_rect)

		draw_string(font, Vector2(box_rect.position.x, box_rect.position.y + 24), feedback_text, HORIZONTAL_ALIGNMENT_CENTER, box_w, 15, feedback_color)

	if current_state != PestState.RUNNING and current_state != PestState.FLEEING:
		return

	# 2. Отрисовка существа
	if pest_type == PestType.MOUSE:
		_draw_mouse()
	else:
		_draw_beetle()


## Отрисовка анимированной мультяшной мышки
func _draw_mouse() -> void:
	var dir: float = move_dir
	var run_cycle: float = sin(anim_time * 24.0)
	var bob_y: float = -absf(run_cycle) * 3.5

	# Длинный изогнутый хвостик мышки сзади
	var tail_p0: Vector2 = Vector2(-dir * 18.0, 3.0 + bob_y)
	var tail_p1: Vector2 = tail_p0 + Vector2(-dir * 14.0, -8.0 + run_cycle * 4.0)
	var tail_p2: Vector2 = tail_p0 + Vector2(-dir * 24.0, -2.0 - run_cycle * 6.0)
	draw_line(tail_p0, tail_p1, Color(0.92, 0.65, 0.70), 2.5)
	draw_line(tail_p1, tail_p2, Color(0.92, 0.65, 0.70), 2.0)

	# Лапки
	var paw_f: Vector2 = Vector2(dir * 10.0, 11.0 + run_cycle * 3.0)
	var paw_b: Vector2 = Vector2(-dir * 10.0, 11.0 - run_cycle * 3.0)
	draw_circle(paw_f, 3.0, Color(0.90, 0.60, 0.65))
	draw_circle(paw_b, 3.0, Color(0.90, 0.60, 0.65))

	# Тело (серая шерстка)
	draw_circle(Vector2(0, bob_y), 16.0, Color(0.52, 0.50, 0.48))
	draw_circle(Vector2(dir * 6.0, bob_y + 1.0), 13.0, Color(0.58, 0.56, 0.54))

	# Светлое пузико
	draw_circle(Vector2(0, 4.0 + bob_y), 9.0, Color(0.78, 0.76, 0.74))

	# Голова и мордочка
	var head_center: Vector2 = Vector2(dir * 16.0, -2.0 + bob_y)
	draw_circle(head_center, 9.0, Color(0.55, 0.52, 0.50))

	# Розовый носик
	var nose_pos: Vector2 = head_center + Vector2(dir * 9.0, 2.0)
	draw_circle(nose_pos, 3.0, Color(0.95, 0.55, 0.65))

	# Отрисовка предмета в зубах у мышки (сыр, колбаса, гриб, монетка)
	if mouse_carry != MouseCarry.NOTHING:
		var item_pos: Vector2 = nose_pos + Vector2(dir * 8.0, -1.0)
		match mouse_carry:
			MouseCarry.CHEESE:
				# Желтый треугольный ломтик сыра с дырочками
				var tri_cheese: PackedVector2Array = [
					item_pos + Vector2(dir * 8.0, 4.0),
					item_pos + Vector2(-dir * 4.0, -7.0),
					item_pos + Vector2(-dir * 4.0, 7.0)
				]
				draw_colored_polygon(tri_cheese, Color(1.0, 0.85, 0.25))
				draw_circle(item_pos + Vector2(-dir * 1.0, 0.0), 1.8, Color(0.88, 0.70, 0.15))
				draw_circle(item_pos + Vector2(dir * 3.0, 2.0), 1.3, Color(0.88, 0.70, 0.15))

			MouseCarry.SAUSAGE:
				# Румяный кружочек колбаски / пепперони
				draw_circle(item_pos, 8.5, Color(0.88, 0.28, 0.22))
				draw_circle(item_pos, 8.5, Color(0.55, 0.16, 0.12), false, 1.5)
				draw_circle(item_pos + Vector2(-2, -2), 1.4, Color.WHITE)
				draw_circle(item_pos + Vector2(2, 2), 1.4, Color.WHITE)

			MouseCarry.MUSHROOM:
				# Шляпка и ножка грибочка
				draw_circle(item_pos + Vector2(0, -3), 7.0, Color(0.95, 0.92, 0.88))
				draw_circle(item_pos + Vector2(0, -3), 7.0, Color(0.60, 0.52, 0.45), false, 1.5)
				draw_rect(Rect2(item_pos.x - 2, item_pos.y - 1, 4, 7), Color(0.88, 0.84, 0.78))

			MouseCarry.COIN:
				# Блестящая золотая монетка
				draw_circle(item_pos, 6.5, Color(1.0, 0.84, 0.22))
				draw_circle(item_pos, 6.5, Color(0.78, 0.62, 0.14), false, 1.5)
				draw_circle(item_pos + Vector2(-1, -1), 1.8, Color(1, 1, 1, 0.7))

	# Усики
	draw_line(nose_pos, nose_pos + Vector2(dir * 10.0, -4.0), Color(0.2, 0.2, 0.2, 0.6), 1.0)
	draw_line(nose_pos, nose_pos + Vector2(dir * 10.0, 4.0), Color(0.2, 0.2, 0.2, 0.6), 1.0)

	# Круглые розовые ушки
	var ear_pos: Vector2 = head_center + Vector2(-dir * 3.0, -10.0)
	draw_circle(ear_pos, 6.5, Color(0.55, 0.52, 0.50))
	draw_circle(ear_pos, 4.5, Color(0.95, 0.68, 0.75))

	# Глазик
	var eye_pos: Vector2 = head_center + Vector2(dir * 3.0, -3.0)
	if current_state == PestState.FLEEING:
		# Испуганные круглые глаза
		draw_circle(eye_pos, 4.5, Color.WHITE)
		draw_circle(eye_pos, 2.5, Color.BLACK)
	else:
		draw_circle(eye_pos, 2.8, Color(0.1, 0.1, 0.1))
		draw_circle(eye_pos + Vector2(dir * 0.8, -0.8), 1.0, Color.WHITE)


## Отрисовка быстрого блестящего жучка
func _draw_beetle() -> void:
	var dir: float = move_dir
	var leg_cycle: float = sin(anim_time * 28.0)

	# 6 лапок жука
	for i in range(3):
		var x_off: float = float(i - 1) * 9.0
		var phase: float = leg_cycle if i % 2 == 0 else -leg_cycle
		var leg_top: Vector2 = Vector2(x_off, -1.0)
		var leg_bot: Vector2 = Vector2(x_off, 1.0)
		draw_line(leg_top, leg_top + Vector2(-dir * 4.0, -8.0 + phase * 4.0), Color(0.18, 0.15, 0.12), 2.0)
		draw_line(leg_bot, leg_bot + Vector2(-dir * 4.0, 8.0 - phase * 4.0), Color(0.18, 0.15, 0.12), 2.0)

	# Панцирь жука (темно-изумрудный / бронзовый с блеском)
	draw_circle(Vector2(0, 0), 12.0, Color(0.32, 0.22, 0.15))
	draw_circle(Vector2(-dir * 2.0, 0), 11.0, Color(0.42, 0.28, 0.18))
	# Разделительная полоска панциря
	draw_line(Vector2(-12, 0), Vector2(8, 0), Color(0.18, 0.12, 0.08), 1.5)
	# Блик на хитине
	draw_circle(Vector2(-dir * 3.0, -4.0), 3.0, Color(0.70, 0.55, 0.40, 0.65))

	# Головка
	var head_pos: Vector2 = Vector2(dir * 13.0, 0)
	draw_circle(head_pos, 6.0, Color(0.22, 0.16, 0.12))

	# Усики
	draw_line(head_pos, head_pos + Vector2(dir * 10.0, -7.0), Color(0.2, 0.15, 0.1), 1.5)
	draw_line(head_pos, head_pos + Vector2(dir * 10.0, 7.0), Color(0.2, 0.15, 0.1), 1.5)
