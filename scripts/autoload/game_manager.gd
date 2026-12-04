extends Node

## GameManager — глобальный менеджер состояния игры Good Pizza, Great Pizza.
## Управляет открывающей сценой, сюжетом, обучением, экономикой, тестом, рецептами, днем и сохранениями.

enum State {
	TITLE_SCREEN,           # 0: Стартовый экран / главное меню
	STORY_CUTSCENE,         # 1: Сюжетное вступление (город и соперник)
	DAY_TRANSITION,         # 2: Заставка "День 1"
	CUSTOMER_ORDER,         # 3: Прием заказа в зале
	TRANSITION_TO_KITCHEN,  # 4: Переход на кухню
	PIZZA_PREP,             # 5: Сборка пиццы (тесто, соус, сыр, колбаса и т.д.)
	OVEN_BAKING,            # 6: Выпекание в конвейерной печи
	PIZZA_CUTTING,          # 7: Нарезка и упаковка в коробку
	TRANSITION_TO_HALL,     # 8: Возврат в зал
	DELIVERY,               # 9: Подача пиццы клиенту и расчет
	NEWS_BROADCAST,         # 10: Телепередача Pizza News Network (PNN)
	DAY_REPORT,             # 11: Финансовый отчет за день
	SHOP                    # 12: Магазин ремонта, мебели и ингредиентов
}

signal state_changed(old_state: int, new_state: int)
signal money_changed(new_amount: float)
signal day_started(day_number: int)
signal day_ended()
signal customer_served(tip: float, satisfaction: float)
signal patience_changed(new_patience: float)
signal dough_restocked(dough_type: StringName)
signal tutorial_step_changed(step: int)
signal settings_changed()
signal order_started(order_dict: Dictionary)
signal screen_shake_requested(intensity: float, duration: float)
signal rush_hour_started(duration: float)
signal rush_hour_ended(success: bool)
signal pest_appeared(pest_type: int)
signal pest_resolved(caught: bool)

const SAVE_PATH: String = "user://pizza_save.json"

# Стоимость ингредиентов за использование
const INGREDIENT_COSTS: Dictionary = {
	&"dough_white": 1.50,
	&"dough_wheat": 2.00,
	&"sauce": 1.50,
	&"cheese": 2.00,
	&"sausage": 3.00,
	&"pepperoni": 3.00,
	&"mushroom": 2.50,
	&"olive": 2.50,
	&"onion": 2.00,
	&"pepper": 2.50,
	&"bacon": 3.50,
	&"pesto": 2.00
}

# Текущее состояние
var state: State = State.TITLE_SCREEN

# Настройки игры
var sound_enabled: bool = true
var music_enabled: bool = true
var pizzeria_name: String = "Уютная Пицца"

# Прогресс прохождения и обучения
var has_completed_opening: bool = false
var is_tutorial_active: bool = false
var tutorial_step: int = 1 # 1: Тесто, 2: Соус, 3: Сыр, 4: Печь, 5: Нарезка, 6: Коробка, 7: Подача

# Финансы
var money: float = 120.00
var gems: int = 15
var daily_earnings: float = 0.0
var daily_ingredient_expenses: float = 0.0
var daily_other_expenses: float = 0.0
var daily_tips: float = 0.0
var daily_rent: float = 35.00

# День и часы (12:00 до 21:00)
var day: int = 1
var day_time: float = 12.0
var customers_served_today: int = 0
var max_customers_per_day: int = 4
var happy_customers_today: int = 0

# Заказ и текущая пицца
var current_pizza: PizzaData = null
var current_order: Dictionary = {}
var customer_patience: float = 100.0

# Случайные события: Час пик (Rush Hour)
var is_rush_hour: bool = false
var rush_timer: float = 0.0
const RUSH_TIME_LIMIT: float = 25.0
var rush_order_success: bool = false
var rush_order_failed: bool = false
var has_rush_today: bool = false
var rush_done_today: bool = false

# Случайные события: Вредитель (мышь / жук)
var pest_penalty_active: bool = false

# Запасы теста
const MAX_DOUGH_STOCK: int = 6
var dough_white_count: int = 6
var dough_wheat_count: int = 6

# Доступные ингредиенты
var unlocked_ingredients: Dictionary = {
	&"dough_white": true,
	&"dough_wheat": true,
	&"sauce": true,
	&"cheese": true,
	&"sausage": true
}

# Шрифт Nunito с кириллицей
var main_font: FontFile = null

# Купленные улучшения
var upgrades: Dictionary = {}

# Разблокированные рецепты в Книге рецептов (Коллекция)
var unlocked_recipes: Dictionary = {
	"cheese": false,       # Сырная пицца
	"pepperoni": false,    # Пепперони
	"marinara": false,     # Маринара
	"half_half": false,    # Половинка (Инь-Янь)
	"smiley": false        # Смайлик
}
signal recipe_unlocked(recipe_key: String, recipe_info: Dictionary)


# Звуковые эффекты ASMR
var sfx_streams: Dictionary = {}
var sfx_player: AudioStreamPlayer = null


func _ready() -> void:
	_load_custom_font()
	_init_sfx()
	current_pizza = PizzaData.new()
	load_game()
	# При запуске всегда открываем стартовый экран
	state = State.TITLE_SCREEN


func _init_sfx() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SFXPlayer"
	add_child(sfx_player)

	var sound_files: Dictionary = {
		"dough_slap": "res://assets/audio/sfx/dough_slap.wav",
		"knife_cut": "res://assets/audio/sfx/knife_cut.wav",
		"sauce_spread": "res://assets/audio/sfx/sauce_spread.wav",
		"cheese_shred": "res://assets/audio/sfx/cheese_shred.wav",
		"door_bell": "res://assets/audio/sfx/door_bell.wav",
		"coins": "res://assets/audio/sfx/coins.wav"
	}

	for key: String in sound_files.keys():
		var path: String = sound_files[key]
		if FileAccess.file_exists(path):
			var stream: AudioStreamWAV = AudioStreamWAV.new()
			var fa: FileAccess = FileAccess.open(path, FileAccess.READ)
			if fa:
				var bytes: PackedByteArray = fa.get_buffer(fa.get_length())
				fa.close()
				# Простая загрузка wav байтов в AudioStreamWAV
				if bytes.size() > 44:
					stream.data = bytes.slice(44)
					stream.format = AudioStreamWAV.FORMAT_16_BITS
					stream.mix_rate = 44100
					sfx_streams[key] = stream


func request_screen_shake(intensity: float = 6.0, duration: float = 0.2) -> void:
	screen_shake_requested.emit(intensity, duration)


func play_sfx(sfx_name: String) -> void:
	if not sound_enabled:
		return
	if sfx_streams.has(sfx_name) and sfx_player:
		sfx_player.stream = sfx_streams[sfx_name]
		sfx_player.play()


func _load_custom_font() -> void:
	main_font = FontFile.new()
	var err: Error = main_font.load_dynamic_font("res://assets/fonts/Nunito-Bold.ttf")
	if err != OK:
		main_font = null


func get_main_font() -> Font:
	if main_font != null:
		return main_font
	return ThemeDB.fallback_font


func _process(delta: float) -> void:
	if state == State.CUSTOMER_ORDER or state == State.PIZZA_PREP or state == State.OVEN_BAKING or state == State.PIZZA_CUTTING:
		# Во время обучения время не тикает, чтобы игрок мог спокойно учиться
		if not is_tutorial_active:
			# Скорость хода игрового времени: 1 игровой день = около 210 секунд (~3.5 минуты) вместо резких скачков
			day_time = minf(21.0, day_time + (delta * (9.0 / 210.0)))

	# Обновление таймера события «Час пик» (25 секунд)
	if is_rush_hour and not rush_order_failed and not rush_order_success:
		if state in [State.CUSTOMER_ORDER, State.TRANSITION_TO_KITCHEN, State.PIZZA_PREP, State.OVEN_BAKING, State.PIZZA_CUTTING, State.TRANSITION_TO_HALL, State.DELIVERY]:
			rush_timer = maxf(0.0, rush_timer - delta)
			if rush_timer <= 0.0:
				rush_order_failed = true
				decrease_patience(40.0)
				request_screen_shake(5.0, 0.3)
				rush_hour_ended.emit(false)


func get_formatted_time() -> String:
	var hours: int = int(floor(day_time))
	var minutes: int = int(floor((day_time - float(hours)) * 60.0))
	var period: String = "PM"
	var display_hours: int = hours
	if display_hours > 12:
		display_hours -= 12
	return "%d:%02d %s" % [display_hours, minutes, period]


func change_state(new_state: State) -> void:
	if state == new_state:
		return
	var old_state: State = state
	state = new_state
	state_changed.emit(old_state, new_state)


func set_tutorial_step(step: int) -> void:
	tutorial_step = step
	tutorial_step_changed.emit(tutorial_step)


func add_money(amount: float) -> void:
	if amount <= 0.0:
		return
	money += amount
	daily_earnings += amount
	money_changed.emit(money)
	save_game()


func spend_money(amount: float, is_ingredient: bool = false) -> bool:
	if amount <= 0.0:
		return true
	if money < amount:
		if not is_ingredient:
			return false
	money -= amount
	if is_ingredient:
		daily_ingredient_expenses += amount
	else:
		daily_other_expenses += amount
	money_changed.emit(money)
	save_game()
	return true


func deduct_ingredient_cost(type: StringName) -> bool:
	var cost: float = INGREDIENT_COSTS.get(type, 0.0)
	if cost > 0.0:
		return spend_money(cost, true)
	return true


func use_dough(dough_type: StringName) -> bool:
	if dough_type == &"wheat":
		if not unlocked_ingredients.get(&"dough_wheat", true):
			return false
		deduct_ingredient_cost(&"dough_wheat")
		dough_wheat_count -= 1
		if dough_wheat_count <= 0:
			refill_dough(&"wheat")
		return true
	else:
		deduct_ingredient_cost(&"dough_white")
		dough_white_count -= 1
		if dough_white_count <= 0:
			refill_dough(&"white")
		return true


func refill_dough(dough_type: StringName) -> void:
	if dough_type == &"wheat":
		dough_wheat_count = MAX_DOUGH_STOCK
	else:
		dough_white_count = MAX_DOUGH_STOCK
	dough_restocked.emit(dough_type)


func is_ingredient_unlocked(type: StringName) -> bool:
	return unlocked_ingredients.get(type, false)


func unlock_ingredient(type: StringName) -> void:
	unlocked_ingredients[type] = true
	save_game()


func is_upgraded(upgrade_id: String) -> bool:
	return upgrades.get(upgrade_id, false)


func buy_upgrade(upgrade_id: String, cost: float) -> bool:
	if is_upgraded(upgrade_id):
		return false
	if spend_money(cost, false):
		upgrades[upgrade_id] = true
		save_game()
		return true
	return false


## Начать новую игру с сюжетного вступления
func start_new_game_sequence() -> void:
	day = 1
	money = 100.0
	gems = 15
	has_completed_opening = false
	is_tutorial_active = true
	tutorial_step = 1
	upgrades.clear()
	unlocked_ingredients = {
		&"dough_white": true,
		&"dough_wheat": true,
		&"sauce": true,
		&"cheese": true,
		&"sausage": true
	}
	save_game()
	change_state(State.STORY_CUTSCENE)


## Начать день 1 после сюжетного вступления
func start_day_one() -> void:
	day = 1
	change_state(State.DAY_TRANSITION)


func start_day() -> void:
	customers_served_today = 0
	happy_customers_today = 0
	daily_earnings = 0.0
	daily_ingredient_expenses = 0.0
	daily_other_expenses = 0.0
	daily_tips = 0.0
	day_time = 12.0
	dough_white_count = MAX_DOUGH_STOCK
	dough_wheat_count = MAX_DOUGH_STOCK

	# Сброс событий дня
	is_rush_hour = false
	rush_timer = 0.0
	rush_order_failed = false
	rush_order_success = false
	rush_done_today = false
	pest_penalty_active = false
	# Час пик происходит раз в пару дней (каждый четный день)
	has_rush_today = (day >= 2 and day % 2 == 0)

	day_started.emit(day)

	if day == 1 and not has_completed_opening:
		# Обучающий первый заказ: Классическая сырная пицца от первого клиента / соперника
		is_tutorial_active = true
		tutorial_step = 1
		start_tutorial_order()
	else:
		start_new_order()


func start_tutorial_order() -> void:
	play_sfx("door_bell")
	current_pizza = PizzaData.new()
	current_order = {
		"recipe_id": "tutorial_cheese",
		"customer_id": &"schoolboy",
		"riddle_text": "Здравствуйте! Поздравляю с открытием пиццерии! Мне, пожалуйста, одну классическую сырную пиццу!",
		"plain_text": "Обучающий заказ: Белое тесто, томатный соус, сыр моцарелла. Запечь в печи и нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 12,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	}
	customer_patience = 100.0
	patience_changed.emit(customer_patience)
	order_started.emit(current_order)
	change_state(State.CUSTOMER_ORDER)


func start_new_order() -> void:
	play_sfx("door_bell")
	current_pizza = PizzaData.new()
	current_order = RecipeDatabase.get_random_order(day, unlocked_ingredients)
	customer_patience = 100.0

	# Проверяем, запускается ли событие "Час пик"
	is_rush_hour = false
	rush_order_failed = false
	rush_order_success = false
	if has_rush_today and not rush_done_today and customers_served_today >= 1:
		is_rush_hour = true
		rush_done_today = true
		rush_timer = RUSH_TIME_LIMIT
		rush_hour_started.emit(RUSH_TIME_LIMIT)

		# Добавляем экстренную реплику к заказу
		current_order["riddle_text"] = "⚡ ЧАС ПИК! Я дико опаздываю на поезд, у вас ровно 25 СЕКУНД! Успеете сделать быстро — дам ДВОЙНЫЕ чаевые! Время пошло!"
		current_order["plain_text"] = "⚡ СРОЧНЫЙ ЗАКАЗ (25 сек, x2 ЧАЕВЫЕ): " + current_order.get("plain_text", "")

	patience_changed.emit(customer_patience)
	order_started.emit(current_order)
	change_state(State.CUSTOMER_ORDER)


func ask_what() -> String:
	if not is_tutorial_active:
		decrease_patience(8.0)
	return current_order.get("plain_text", "")


func decrease_patience(amount: float) -> void:
	if is_tutorial_active:
		return
	customer_patience = maxf(0.0, customer_patience - amount)
	patience_changed.emit(customer_patience)


func on_pest_caught() -> void:
	pest_penalty_active = false
	pest_resolved.emit(true)
	add_money(2.0) # Маленький приятный бонус за реакцию
	play_sfx("coins")


func on_pest_escaped_unnoticed_failed() -> void:
	pest_penalty_active = true
	decrease_patience(25.0)
	request_screen_shake(4.0, 0.25)
	pest_resolved.emit(false)


func serve_pizza() -> Dictionary:
	var result: Dictionary = RecipeDatabase.validate_pizza(current_pizza, current_order)
	var final_score: float = result.get("score", 0.0)
	var payment: float = float(result.get("payment", 0))
	var raw_tip: float = float(result.get("tip", 0))

	if is_upgraded("renovation_tip_jar"):
		raw_tip *= 1.25

	# Кот-манеки: дает +5% к чаевым
	if is_upgraded("decor_maneki_cat"):
		raw_tip *= 1.05

	# Проверка разблокировки в Книгу рецептов при идеальной или хорошей сборке (score >= 0.75)
	if final_score >= 0.75:
		_check_and_unlock_recipe(current_order.get("recipe_id", ""))

	# Обработка события «Час пик»: успел за 25 секунд — получи двойные чаевые!
	if is_rush_hour:
		if rush_timer > 0.0 and final_score >= 0.5:
			rush_order_success = true
			raw_tip *= 2.0  # ДВОЙНЫЕ чаевые за супер-скорость!
			result["rush_bonus"] = true
			result["compliment"] = "⚡ НЕВЕРОЯТНО! Вы успели за 25 секунд! Держите ДВОЙНЫЕ чаевые! 🚀"
			rush_hour_ended.emit(true)
		else:
			rush_order_success = false
			result["rush_bonus"] = false
			if rush_timer <= 0.0:
				result["issues"].insert(0, "Вы не уложились в 25 секунд! Время вышло, я опоздал!")
			rush_hour_ended.emit(false)

	# Обработка события «Вредитель»: если клиент заметил мышь/жука — чаевые снижаются
	if pest_penalty_active:
		raw_tip *= 0.5
		result["issues"].append("Фу! У вас тут мышь бегала прямо по столу! Какая антисанитария!")

	var patience_mult: float = clampf(customer_patience / 100.0, 0.0, 1.0)
	var tip: float = snappedf(raw_tip * patience_mult, 0.01)

	if is_tutorial_active:
		# Во время обучающего заказа гарантируем щедрую первую оплату
		payment = 12.0
		tip = 5.0
		result["issues"] = []
		result["score"] = 1.0
		has_completed_opening = true
		is_tutorial_active = false
		save_game()

	result["tip"] = tip
	result["payment"] = payment

	var total_income: float = payment + tip
	if total_income > 0.0:
		add_money(total_income)
		daily_tips += tip
		play_sfx("coins")

	customers_served_today += 1
	if final_score >= 0.75:
		happy_customers_today += 1

	is_rush_hour = false
	pest_penalty_active = false

	customer_served.emit(tip, final_score)
	return result


func _check_and_unlock_recipe(recipe_id: String) -> void:
	var key: String = ""
	var info: Dictionary = {}

	match recipe_id:
		"cheese_no_meat", "classic_cheese":
			key = "cheese"
			info = {
				"name": "Сырная пицца",
				"desc": "Хрустящее тесто, насыщенный томатный соус и тянущийся сливочный сыр.",
				"ingredients": "Тесто + Соус + Сыр",
				"icon": "🧀"
			}
		"classic_pepperoni":
			key = "pepperoni"
			info = {
				"name": "Пепперони",
				"desc": "Нестареющая классика с пикантными румяными кружочками колбаски.",
				"ingredients": "Тесто + Соус + Сыр + Пепперони (18 шт)",
				"icon": "🍕"
			}
		"marinara_sauce_only":
			key = "marinara"
			info = {
				"name": "Маринара",
				"desc": "Хрустящая лепешка, щедро залитая сочным томатным соусом без сыра.",
				"ingredients": "Тесто + Томатный соус",
				"icon": "🍅"
			}
		"riddle_yin_yang":
			key = "half_half"
			info = {
				"name": "Половинка (Инь-Янь)",
				"desc": "Гармония двух миров: сырная сторона и сторона с пепперони.",
				"ingredients": "Соус + Сыр + Пепперони строго на 1/2",
				"icon": "☯️"
			}
		"riddle_smiley":
			key = "smiley"
			info = {
				"name": "Смайлик",
				"desc": "Пицца, дарящая улыбку: глазки и добрая улыбка из пепперони.",
				"ingredients": "Соус + Сыр + Пепперони в виде улыбки",
				"icon": "😊"
			}

	if key != "" and not unlocked_recipes.get(key, false):
		unlocked_recipes[key] = true
		recipe_unlocked.emit(key, info)
		save_game()


func end_day() -> void:
	spend_money(daily_rent, false)
	change_state(State.NEWS_BROADCAST)
	day_ended.emit()


func advance_to_next_day() -> void:
	day += 1
	save_game()
	change_state(State.DAY_TRANSITION)


## Сохранение игры в JSON
func save_game() -> void:
	var data: Dictionary = {
		"day": day,
		"money": money,
		"gems": gems,
		"has_completed_opening": has_completed_opening,
		"sound_enabled": sound_enabled,
		"music_enabled": music_enabled,
		"pizzeria_name": pizzeria_name,
		"upgrades": upgrades,
		"unlocked_recipes": unlocked_recipes,
		"unlocked_ingredients": {}
	}
	for k: StringName in unlocked_ingredients.keys():
		data["unlocked_ingredients"][str(k)] = unlocked_ingredients[k]

	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))
		file.close()


## Загрузка игры из JSON
func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var text: String = file.get_as_text()
	file.close()

	var test_json = JSON.new()
	var err = test_json.parse(text)
	if err != OK:
		return

	var data = test_json.data
	if data is Dictionary:
		day = int(data.get("day", 1))
		money = float(data.get("money", 100.0))
		gems = int(data.get("gems", 15))
		has_completed_opening = bool(data.get("has_completed_opening", false))
		sound_enabled = bool(data.get("sound_enabled", true))
		music_enabled = bool(data.get("music_enabled", true))
		pizzeria_name = str(data.get("pizzeria_name", "Уютная Пицца"))
		upgrades = data.get("upgrades", {})
		var rec_data: Dictionary = data.get("unlocked_recipes", {})
		for rk: String in rec_data.keys():
			unlocked_recipes[rk] = bool(rec_data[rk])

		var unl: Dictionary = data.get("unlocked_ingredients", {})
		for k in unl.keys():
			unlocked_ingredients[StringName(k)] = bool(unl[k])
