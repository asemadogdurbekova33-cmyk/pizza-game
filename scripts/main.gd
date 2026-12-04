extends Node2D

## Main — Главный координатор сцены игры Good Pizza, Great Pizza (1280x720).
## Управляет плавным перемещением камеры между залом (Hall) и кухней (Kitchen),
## вступительной историей, экранами PNN News, отчетом дня и магазином.

@onready var hall: Node2D = $Hall
@onready var kitchen: Node2D = $Kitchen
@onready var news_broadcast: CanvasLayer = $NewsBroadcast
@onready var day_report: CanvasLayer = $DayReport
@onready var shop: CanvasLayer = $Shop
@onready var tutorial_overlay: CanvasLayer = $TutorialOverlay
@onready var title_screen: CanvasLayer = $TitleScreen
@onready var story_cutscene: CanvasLayer = $StoryCutscene
@onready var day_transition: CanvasLayer = $DayTransition
const RecipeBookScript = preload("res://scripts/ui/recipe_book.gd")
var recipe_book: CanvasLayer = null

var camera: Camera2D = null
var camera_tween: Tween = null
var base_camera_pos: Vector2 = Vector2(640, 360)
var shake_intensity: float = 0.0
var shake_duration: float = 0.0

const HALL_CAM_POS: Vector2 = Vector2(640, 360)
const KITCHEN_CAM_POS: Vector2 = Vector2(1920, 360)

var is_in_kitchen: bool = false
var pest: Pest = null


func _ready() -> void:
	# Настройка камеры
	camera = get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		camera = Camera2D.new()
		camera.name = "Camera2D"
		add_child(camera)

	camera.position = HALL_CAM_POS
	camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	camera.make_current()

	# Инициализация вредителя (мышь/жук на краю стола)
	pest = get_node_or_null("Pest") as Pest
	if pest == null:
		pest = Pest.new()
		pest.name = "Pest"
		pest.z_index = 60 # Поверх прилавка и элементов кухни
		add_child(pest)

	# Подключение навигации зала и кухни
	if hall:
		hall.navigate_to_kitchen.connect(_go_to_kitchen)
	if kitchen:
		kitchen.navigate_to_hall.connect(_go_to_hall)

	# Инициализация Книги Рецептов
	recipe_book = get_node_or_null("RecipeBook") as CanvasLayer
	if recipe_book == null:
		recipe_book = RecipeBookScript.new()
		recipe_book.name = "RecipeBook"
		add_child(recipe_book)

	if GameManager:
		GameManager.state_changed.connect(_on_state_changed)
		GameManager.day_started.connect(_on_day_started)
		GameManager.screen_shake_requested.connect(_on_screen_shake_requested)

	if news_broadcast:
		news_broadcast.news_finished.connect(_on_news_finished)

	# Подключение сигналов открывающей последовательности
	if title_screen:
		title_screen.start_game_clicked.connect(_on_title_start_game)
	if story_cutscene:
		story_cutscene.cutscene_finished.connect(_on_story_finished)
	if day_transition:
		day_transition.transition_completed.connect(_on_day_transition_completed)

	# Первоначальная настройка экранов
	if GameManager:
		if GameManager.state == GameManager.State.TITLE_SCREEN:
			_show_title_screen()
		elif GameManager.state == GameManager.State.STORY_CUTSCENE:
			_show_story_cutscene()
		elif GameManager.state == GameManager.State.DAY_TRANSITION:
			_show_day_transition()
		else:
			_hide_all_opening_screens()


func _unhandled_input(event: InputEvent) -> void:
	# Во время заставки и сюжетных экранов блокируем переключение кухни
	if GameManager:
		if GameManager.state in [GameManager.State.TITLE_SCREEN, GameManager.State.STORY_CUTSCENE, GameManager.State.DAY_TRANSITION]:
			return

	# Горячие клавиши для переключения между залом и кухней
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.keycode == KEY_SPACE:
			if is_in_kitchen:
				_go_to_hall()
			else:
				_go_to_kitchen()
		elif event.keycode == KEY_ESCAPE:
			if GameManager:
				if GameManager.state == GameManager.State.SHOP:
					GameManager.change_state(GameManager.State.CUSTOMER_ORDER)
				elif GameManager.state == GameManager.State.CUSTOMER_ORDER:
					GameManager.change_state(GameManager.State.SHOP)


func _process(delta: float) -> void:
	if shake_duration > 0.0:
		shake_duration = maxf(0.0, shake_duration - delta)
		if camera:
			var offset: Vector2 = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))
			camera.position = base_camera_pos + offset
	else:
		if camera and camera_tween == null or (camera_tween and not camera_tween.is_running()):
			camera.position = base_camera_pos


func _on_screen_shake_requested(intensity: float, duration: float) -> void:
	shake_intensity = intensity
	shake_duration = duration


func _go_to_kitchen() -> void:
	if is_in_kitchen:
		return
	is_in_kitchen = true
	base_camera_pos = KITCHEN_CAM_POS
	_tween_camera(KITCHEN_CAM_POS)
	if GameManager:
		GameManager.change_state(GameManager.State.PIZZA_PREP)


func _go_to_hall() -> void:
	if not is_in_kitchen:
		return
	is_in_kitchen = false
	base_camera_pos = HALL_CAM_POS
	_tween_camera(HALL_CAM_POS)
	if GameManager:
		GameManager.change_state(GameManager.State.CUSTOMER_ORDER)


func _tween_camera(target: Vector2) -> void:
	if camera_tween and camera_tween.is_valid():
		camera_tween.kill()

	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_QUAD)
	camera_tween.set_ease(Tween.EASE_OUT)
	camera_tween.tween_property(camera, "position", target, 0.45)


# --- Обработчики открытия игры ---

func _on_title_start_game() -> void:
	if GameManager:
		GameManager.start_new_game_sequence()


func _on_story_finished() -> void:
	if GameManager:
		GameManager.start_day_one()


func _on_day_transition_completed() -> void:
	_hide_all_opening_screens()
	_go_to_hall()


func _show_title_screen() -> void:
	is_in_kitchen = false
	if camera:
		camera.position = HALL_CAM_POS
	if title_screen:
		title_screen.visible = true
	if story_cutscene:
		story_cutscene.visible = false
	if day_transition:
		day_transition.visible = false


func _show_story_cutscene() -> void:
	is_in_kitchen = false
	if camera:
		camera.position = HALL_CAM_POS
	if title_screen:
		title_screen.visible = false
	if story_cutscene:
		story_cutscene.start_cutscene()
	if day_transition:
		day_transition.visible = false


func _show_day_transition() -> void:
	is_in_kitchen = false
	if camera:
		camera.position = HALL_CAM_POS
	if title_screen:
		title_screen.visible = false
	if story_cutscene:
		story_cutscene.visible = false
	if day_transition:
		var d: int = 1
		if GameManager:
			d = GameManager.day
		day_transition.play_day_transition(d)


func _hide_all_opening_screens() -> void:
	if title_screen:
		title_screen.visible = false
	if story_cutscene:
		story_cutscene.visible = false
	if day_transition:
		day_transition.visible = false


func _on_state_changed(_old_s: int, new_s: int) -> void:
	match new_s:
		GameManager.State.TITLE_SCREEN:
			_show_title_screen()

		GameManager.State.STORY_CUTSCENE:
			_show_story_cutscene()

		GameManager.State.DAY_TRANSITION:
			_show_day_transition()

		GameManager.State.NEWS_BROADCAST:
			_hide_all_opening_screens()
			_go_to_hall()
			if news_broadcast:
				news_broadcast.show_news(GameManager.day)

		GameManager.State.DAY_REPORT:
			_hide_all_opening_screens()
			_go_to_hall()
			if news_broadcast:
				news_broadcast.hide_news()
			if day_report:
				day_report.show_report()

		GameManager.State.SHOP:
			_hide_all_opening_screens()
			if shop:
				shop.show_shop()

		GameManager.State.CUSTOMER_ORDER:
			_hide_all_opening_screens()
			if news_broadcast:
				news_broadcast.hide_news()
			if day_report:
				day_report.hide_report()
			if shop:
				shop.hide_shop()

		GameManager.State.PIZZA_PREP:
			_hide_all_opening_screens()


func _on_news_finished() -> void:
	if GameManager:
		GameManager.change_state(GameManager.State.DAY_REPORT)


func _on_day_started(_day_num: int) -> void:
	is_in_kitchen = false
	if camera:
		camera.position = HALL_CAM_POS
	_hide_all_opening_screens()
	if news_broadcast:
		news_broadcast.hide_news()
	if day_report:
		day_report.hide_report()
	if shop:
		shop.hide_shop()
