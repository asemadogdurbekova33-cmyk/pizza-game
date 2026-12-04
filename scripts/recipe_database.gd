class_name RecipeDatabase
extends RefCounted

## База данных рецептов, заказов и логика оценки пиццы.
## Включает живые естественные диалоги, разнообразных персонажей и гибкую систему подсказок ("Что?").

const INGREDIENT_NAMES_RU: Dictionary = {
	&"sauce": "соус",
	&"cheese": "сыр",
	&"sausage": "пепперони",
	&"pepperoni": "пепперони",
	&"mushroom": "грибы",
	&"olive": "оливки",
	&"onion": "лук",
	&"pepper": "перец",
	&"bacon": "бекон"
}

# Базовый каталог рецептов
const ALL_RECIPES: Array[Dictionary] = [
	# =========================================================================
	# 1. КЛАССИКА И ЗАКАЗЫ-ЗАГАДКИ (ТЕСТО, СОУС, СЫР И ПЕППЕРОНИ)
	# =========================================================================
	{
		# Классика: «Сделай обычную пепперони»
		"recipe_id": "classic_pepperoni",
		"customer_id": &"regular",
		"dialogues": [
			"Сделай обычную пепперони! И не жалей колбаски, иначе я съем коробку от голода!",
			"Мне стандартную пепперони с сыром и томатным соусом! Просто, сытно и божественно.",
			"Обычную пепперони, пожалуйста! Без всяких фокусов, только старая добрая классика.",
			"Привет! Сделай классическую пепперони на 6 кусков. Жду ароматный шедевр!",
			"Пепперони — пища чемпионов! Побольше сыра и аппетитной острой колбаски, шеф!"
		],
		"riddle_text": "Сделай обычную пепперони! И не жалей колбаски, иначе я съем коробку от голода!",
		"plain_text": "Обычное тесто, томатный соус, сыр и пепперони (18 шт). Нарезать на 6 кусочков, обычная прожарка.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 14,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		# Классика: «Сырную пиццу без колбасы»
		"recipe_id": "cheese_no_meat",
		"customer_id": &"regular",
		"dialogues": [
			"Сырную пиццу без колбасы, пожалуйста! Никакого мяса сегодня, только море тянущегося сыра.",
			"Я решил устроить сырный разгрузочный день. Пиццу с сыром и соусом, но строго без колбасы!",
			"Сырную классику без мяса! Если на пицце окажется хоть один кругляш колбасы — я упаду в обморок.",
			"Сделайте мне сырную пиццу без колбасы. Пусть сыр растекается золотым морем!",
			"Мясо — это суета, а сыр — вечность! Сырную пиццу с томатным соусом, без колбасы."
		],
		"riddle_text": "Сырную пиццу без колбасы, пожалуйста! Никакого мяса сегодня, только море тянущегося сыра.",
		"plain_text": "Обычное тесто, томатный соус, сыр. БЕЗ КОЛБАСЫ/ПЕППЕРОНИ! Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 11,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		# Классика: «Лепешку только с соусом (Маринара)»
		"recipe_id": "marinara_sauce_only",
		"customer_id": &"regular",
		"dialogues": [
			"Сделайте лепешку только с соусом (Маринара). Без сыра и без колбасы!",
			"Мне пиццу Маринара! Просто хрустящее тесто, щедро залитое красным томатным соусом. Ни сыра, ни мяса!",
			"Красное море на хрустящей лепешке! Только томатный соус на тесте, сыр и мясо сегодня под строгим запретом.",
			"Я обожаю томатную кислинку! Лепешку с соусом маринара, и больше ничего не нужно. Нарежьте на 6 кусков."
		],
		"riddle_text": "Сделайте лепешку только с соусом (Маринара). Без сыра и без колбасы!",
		"plain_text": "Обычное тесто и томатный соус. БЕЗ СЫРА и БЕЗ КОЛБАСЫ! Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": false,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 9,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"sauce"]
	},
	{
		# Загадка: «Сделай так, чтобы пицца мне улыбнулась»
		"recipe_id": "riddle_smiley",
		"customer_id": &"regular",
		"dialogues": [
			"У меня сегодня был ужасный день... Сделай так, чтобы пицца мне улыбнулась!",
			"Жизнь вокруг стала серой и угрюмой. Хочу открыть коробку, а там пицца мне улыбается!",
			"Шеф, поднимите мне настроение! Сделай так, чтобы пицца мне улыбнулась во все 32 зуба!"
		],
		"riddle_text": "У меня сегодня был ужасный день... Сделай так, чтобы пицца мне улыбнулась!",
		"plain_text": "Пицца-смайлик: тесто, соус, сыр. Выложите пепперони в виде улыбающейся рожицы: два глаза сверху и дугу-улыбку снизу (5-10 шт). Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"is_smiley": true,
		"toppings": [{"type": &"sausage", "ideal_count": 8}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 15,
		"max_tip": 6,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		# Загадка: «Хочу Инь-Янь» (половина только с сыром, половина с пепперони)
		"recipe_id": "riddle_yin_yang",
		"customer_id": &"regular",
		"dialogues": [
			"В мире важен баланс светлого и темного. Хочу Инь-Янь: половина только с сыром, половина с пепперони!",
			"Познай гармонию вселенной в коробке! Сделай пиццу Инь-Янь: одна половина чисто сырная, а вторая с пепперони.",
			"Мой друг любит сыр, а я мясо. Хочу Инь-Янь: строго пополам — сыр на одной половине, пепперони на другой!"
		],
		"riddle_text": "В мире важен баланс светлого и темного. Хочу Инь-Янь: половина только с сыром, половина с пепперони!",
		"plain_text": "Инь-Янь: тесто, соус и сыр. Но пепперони выложите СТРОГО на одну половину (вторая половина чисто сырная!). Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"is_yin_yang": true,
		"toppings": [{"type": &"sausage", "ideal_count": 9}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 15,
		"max_tip": 6,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		# Загадка: «Диетическая» (только тесто и сыр, без соуса)
		"recipe_id": "riddle_dietary",
		"customer_id": &"regular",
		"dialogues": [
			"Я на строгой диете! Доктор запретил томатную кислоту и жирное мясо. Но без сыра я не выживу. Диетическую, пожалуйста: только тесто и сыр, без соуса!",
			"Сделай мне диетическую пиццу! Мой фитнес-тренер убьет меня за томатный соус и колбасу, так что только основа и сыр!",
			"Диетическая пицца — вершина баланса! Никакого красного соуса и никакой колбасы, чисто сыр на хрустящем тесте."
		],
		"riddle_text": "Я на строгой диете! Доктор запретил томатную кислоту и жирное мясо. Но без сыра я не выживу. Диетическую, пожалуйста: только тесто и сыр, без соуса!",
		"plain_text": "Диетическая: обычное тесто и сыр. БЕЗ ТОМАТНОГО СОУСА и БЕЗ КОЛБАСЫ/ПЕППЕРОНИ! Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": false,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 10,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"cheese"]
	},
	{
		# Юмористический заказ: Вампирская пицца (без сыра)
		"recipe_id": "riddle_vampire",
		"customer_id": &"regular",
		"dialogues": [
			"Я не переношу чеснок и белизну сыра! Сделай пиццу для вампира: только красное море соуса и кровавые круги пепперони на тесте. БЕЗ СЫРА!",
			"Никакого сыра, я на темной стороне! Кроваво-красный соус и пряная пепперони на горячем тесте. Сыр забудь!"
		],
		"riddle_text": "Я не переношу чеснок и белизну сыра! Сделай пиццу для вампира: только красное море соуса и кровавые круги пепперони на тесте. БЕЗ СЫРА!",
		"plain_text": "Вампирская: тесто, томатный соус и пепперони (18 шт). БЕЗ СЫРА! Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": false,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 13,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"sausage"]
	},
	{
		# Загадка: Голый корж / Пицца-невидимка
		"recipe_id": "riddle_pure_flatbread",
		"customer_id": &"regular",
		"dialogues": [
			"Сделай пиццу-невидимку! То есть просто запеки голое тесто в печи. Без соуса, без сыра, без колбасы. И резать не нужно!",
			"Мне чисто хрустящую лепешку прямо из печи. Никаких начинок, я дома сам намажу вареньем. Не разрезайте."
		],
		"riddle_text": "Сделай пиццу-невидимку! То есть просто запеки голое тесто в печи. Без соуса, без сыра, без колбасы. И резать не нужно!",
		"plain_text": "Только тесто сразу в печь. Без соуса, сыра и начинок. НЕ РЕЗАТЬ (0 кусков).",
		"dough_type": &"white",
		"needs_sauce": false,
		"needs_cheese": false,
		"toppings": [],
		"desired_cut": 0,
		"desired_bake": "normal",
		"base_price": 8,
		"max_tip": 3,
		"required_ingredients": [&"dough_white"]
	},
	{
		# Экстра-хруст: Двойная прожарка
		"recipe_id": "riddle_crispy_pepperoni",
		"customer_id": &"regular",
		"dialogues": [
			"Прогоните мою пепперони через печь дважды! Я хочу, чтобы она хрустела так, чтобы соседи проснулись!",
			"Сделайте классическую пепперони, но запеките до темно-золотистой корочки (пропустите два раза через печь)!"
		],
		"riddle_text": "Прогоните мою пепперони через печь дважды! Я хочу, чтобы она хрустела так, чтобы соседи проснулись!",
		"plain_text": "Пепперони (тесто, соус, сыр, пепперони). Пропечь ДВАЖДЫ через печь (well_done)! Нарезать на 6 кусков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "well_done",
		"base_price": 15,
		"max_tip": 6,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		# Нарезка на 4 куска
		"recipe_id": "riddle_four_slices",
		"customer_id": &"regular",
		"dialogues": [
			"Сделайте пепперони с сыром и соусом, но порежьте ровно на 4 огромных куска! Меньше кусков — меньше калорий, чистая математика!",
			"Пепперони на четверых голодных друзей! Разделите всего на 4 широких куска."
		],
		"riddle_text": "Сделайте пепперони с сыром и соусом, но порежьте ровно на 4 огромных куска! Меньше кусков — меньше калорий, чистая математика!",
		"plain_text": "Пепперони (тесто, соус, сыр, пепперони). Нарезать ровно на 4 больших куска.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 4,
		"desired_bake": "normal",
		"base_price": 14,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		# Нарезка на 8 кусков
		"recipe_id": "riddle_eight_slices",
		"customer_id": &"regular",
		"dialogues": [
			"Сырную пиццу без мяса, и нарежьте помельче — ровно на 8 кусочков, хочу растянуть удовольствие на весь вечер!",
			"Сырную классику, пожалуйста! Порежьте на 8 аккуратных кусочков для большой компании."
		],
		"riddle_text": "Сырную пиццу без мяса, и нарежьте помельче — ровно на 8 кусочков, хочу растянуть удовольствие на весь вечер!",
		"plain_text": "Сырная пицца (тесто, соус, сыр). Нарезать ровно на 8 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 8,
		"desired_bake": "normal",
		"base_price": 11,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		"recipe_id": "simple_cheese_white",
		"customer_id": &"regular",
		"dialogues": [
			"Здравствуйте! Я обожаю пиццу с большим количеством сыра. Сделайте классику с томатным соусом!",
			"Привет! Сегодня был долгий день, хочется чего-то простого, горячего и очень сырного.",
			"Добрый день! Говорят, мастерство пиццайоло проверяется на сырной пицце. Покажите класс!",
			"Мне, пожалуйста, классическую золотистую сырную пиццу. Чтобы сыр тянулся до самого потолка!",
			"Приветствую! Посоветуйте что-нибудь проверенное. Обычная сырная пицца с соусом подойдет идеально."
		],
		"riddle_text": "Здравствуйте! Я обожаю пиццу с большим количеством сыра. Сделайте классику с томатным соусом!",
		"plain_text": "Обычное тесто, томатный соус, сыр моцарелла. Нарезать на 6 кусочков, обычная прожарка.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 10,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		"recipe_id": "simple_pepperoni_white",
		"customer_id": &"regular",
		"dialogues": [
			"Сегодня хочется чего-нибудь по-настоящему сытного! Добавьте сочной колбаски к сыру.",
			"Можно что-нибудь пикантное с мясными кружочками? Сегодня именно такое настроение!",
			"Я немного тороплюсь, поэтому надеюсь, заказ не займёт много времени. Любимую мясную пиццу с колбасой, пожалуйста.",
			"Здравствуйте! На улице прохладно, хочется горячую пиццу с аппетитной колбаской и сыром.",
			"Посоветуйте что-нибудь сытное. Пицца с колбасой и сыром будет в самый раз!"
		],
		"riddle_text": "Сегодня хочется чего-нибудь по-настоящему сытного! Добавьте сочной колбаски к сыру.",
		"plain_text": "Обычное тесто, томатный соус, сыр и колбаса (18 шт). Нарезать на 6 кусочков, обычная прожарка.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 14,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		"recipe_id": "sausage_no_cheese",
		"customer_id": &"regular",
		"dialogues": [
			"У меня непереносимость лактозы. Можно пиццу с мясной колбаской и томатным соусом, но строго без сыра?",
			"Здравствуйте! Сыр сегодня совершенно не хочется, а вот ароматную колбаску на томатном соусе съем с радостью.",
			"Сделайте пиццу с соусом и колбасой, но сыр добавлять не надо. Чисто мясной вкус!"
		],
		"riddle_text": "У меня непереносимость лактозы. Можно пиццу с мясной колбаской и томатным соусом, но строго без сыра?",
		"plain_text": "Обычное тесто, томатный соус, колбаса (18 шт). БЕЗ СЫРА! Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": false,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 12,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"sauce", &"sausage"]
	},
	{
		"recipe_id": "cheese_no_sauce",
		"customer_id": &"regular",
		"dialogues": [
			"От красного соуса у меня изжога. Сделайте мне хрустящую лепешку с одним только нежным сыром!",
			"Добрый день! Хочу почувствовать чистый сливочный вкус сыра без томатной кислинки. Без соуса, пожалуйста.",
			"Сырную пиццу, но оставьте её белой — не мажьте томатным соусом."
		],
		"riddle_text": "От красного соуса у меня изжога. Сделайте мне хрустящую лепешку с одним только нежным сыром!",
		"plain_text": "Обычное тесто, сыр. БЕЗ ТОМАТНОГО СОУСА. Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": false,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 10,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"cheese"]
	},
	{
		"recipe_id": "simple_flatbread",
		"customer_id": &"regular",
		"dialogues": [
			"Мне просто горячую запеченную основу из печи. Ни соуса, ни сыра, ни начинок. И резать не нужно.",
			"Здравствуйте! Возьму чистое хрустящее тесто прямо из печи. Начинку добавлю дома сам, не разрезайте."
		],
		"riddle_text": "Мне просто горячую запеченную основу из печи. Ни соуса, ни сыра, ни начинок. И резать не нужно.",
		"plain_text": "Обычное тесто сразу в печь. Без соуса, без сыра, без начинок. НЕ РЕЗАТЬ (0 кусочков).",
		"dough_type": &"white",
		"needs_sauce": false,
		"needs_cheese": false,
		"toppings": [],
		"desired_cut": 0,
		"desired_bake": "normal",
		"base_price": 8,
		"max_tip": 3,
		"required_ingredients": [&"dough_white"]
	},
	{
		"recipe_id": "four_slices_cheese",
		"customer_id": &"regular",
		"dialogues": [
			"Сделайте мне сырную пиццу, но порежьте всего на четыре больших куска — люблю широкие слайсы!",
			"Мы перекусим вдвоем с другом, поэтому разделите сырную пиццу ровно на четыре порции."
		],
		"riddle_text": "Сделайте мне сырную пиццу, но порежьте всего на четыре больших куска — люблю широкие слайсы!",
		"plain_text": "Обычное тесто, томатный соус, сыр. Разрезать ровно на 4 больших куска.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 4,
		"desired_bake": "normal",
		"base_price": 10,
		"max_tip": 4,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		"recipe_id": "eight_slices_sausage",
		"customer_id": &"regular",
		"dialogues": [
			"Мне пиццу с сыром и колбаской, и нарежьте помельче — на восемь кусочков, хочу растянуть удовольствие!",
			"Добрый день! Колбасную пиццу, пожалуйста. Разделите её на восемь аккуратных кусочков для компании."
		],
		"riddle_text": "Мне пиццу с сыром и колбаской, и нарежьте помельче — на восемь кусочков, хочу растянуть удовольствие!",
		"plain_text": "Обычное тесто, соус, сыр, колбаса (18 шт). Нарезать на 8 аккуратных кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 8,
		"desired_bake": "normal",
		"base_price": 14,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		"recipe_id": "crispy_well_done_cheese",
		"customer_id": &"regular",
		"dialogues": [
			"Обожаю, когда сыр подрумянился до пузырей, а бортик звонко хрустит! Пропеките сырную пиццу дважды!",
			"Сделайте сырную классику, но оставьте в печи подольше — пусть как следует пропечется и приятно хрустит!"
		],
		"riddle_text": "Обожаю, когда сыр подрумянился до пузырей, а бортик звонко хрустит! Пропеките сырную пиццу дважды!",
		"plain_text": "Обычное тесто, соус, сыр. Хорошо пропеченная (дважды через печь), нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "well_done",
		"base_price": 11,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		"recipe_id": "simple_wheat_cheese",
		"customer_id": &"regular",
		"dialogues": [
			"Я стараюсь правильно питаться и выбираю цельные злаки. Сырную пиццу на темном пшеничном тесте, пожалуйста.",
			"Пшеничное тесто дает такой приятный ореховый привкус... Приготовьте сырную пиццу именно на пшеничной основе!"
		],
		"riddle_text": "Я стараюсь правильно питаться и выбираю цельные злаки. Сырную пиццу на темном пшеничном тесте, пожалуйста.",
		"plain_text": "Темное пшеничное тесто, томатный соус, сыр. Нарезать на 6 кусочков.",
		"dough_type": &"wheat",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 12,
		"max_tip": 5,
		"required_ingredients": [&"dough_wheat", &"sauce", &"cheese"]
	},
	{
		"recipe_id": "simple_wheat_sausage",
		"customer_id": &"regular",
		"dialogues": [
			"Полезное пшеничное тесто и сытная ароматная колбаса — то, что нужно в обеденный перерыв!",
			"Сделайте пиццу с колбаской и сыром на темном пшеничном тесте. Отличное сочетание пользы и вкуса!"
		],
		"riddle_text": "Полезное пшеничное тесто и сытная ароматная колбаса — то, что нужно в обеденный перерыв!",
		"plain_text": "Темное пшеничное тесто, соус, сыр, колбаса (18 шт). Нарезать на 6 кусочков.",
		"dough_type": &"wheat",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 15,
		"max_tip": 6,
		"required_ingredients": [&"dough_wheat", &"sauce", &"cheese", &"sausage"]
	},

	# =========================================================================
	# 2. УЗНАВАЕМЫЕ СЮЖЕТНЫЕ ПЕРСОНАЖИ
	# =========================================================================
	{
		# Шеф-повар Чезаре / Аликанте (твой заносчивый соперник из пиццерии напротив)
		"recipe_id": "char_rival_challenge",
		"customer_id": &"alicante",
		"dialogues": [
			"Ха! Ты думаешь, твоя пиццерия составит мне конкуренцию? Настоящий мастер познается в базовых вещах. Сделай образцовую сырную классику на 6 кусков и докажи!",
			"Ну что, новичок, готов к настоящей проверке? Испеки мне безупречную сырную пиццу с соусом, если вообще умеешь держать тесто в руках!"
		],
		"riddle_text": "Ха! Ты думаешь, твоя пиццерия составит мне конкуренцию? Настоящий мастер познается в базовых вещах. Сделай образцовую сырную классику на 6 кусков и докажи!",
		"plain_text": "Шеф проверяет основы: обычное тесто, соус, сыр. Ровно 6 кусочков, обычная прожарка.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 15,
		"max_tip": 7,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		# Добрый бродяга (бедняк)
		"recipe_id": "char_homeless_help",
		"customer_id": &"homeless",
		"dialogues": [
			"Привет, друг... Целый день на ногах, в животе урчит, а в кармане совсем пусто. Не найдется ли у тебя простой сырной пиццы? Я буду бесконечно благодарен...",
			"Здравствуй, добрый человек... Запах из твоей печи такой чудесный. Угостишь горячей сырной лепешкой голодного странника?"
		],
		"riddle_text": "Привет, друг... Целый день на ногах, в животе урчит, а в кармане совсем пусто. Не найдется ли у тебя простой сырной пиццы? Я буду бесконечно благодарен...",
		"plain_text": "Помогите человеку: обычное тесто, соус, сыр. Нарезать на 6 кусочков. Порадуйте доброго странника!",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 10,
		"max_tip": 6,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese"]
	},
	{
		# Школьник в кепке
		"recipe_id": "char_schoolboy_lunch",
		"customer_id": &"schoolboy",
		"dialogues": [
			"Привет! Ура, большая перемена! У меня как раз есть карманные деньги. Мне пиццу с сыром и колбаской, но без соуса — я кислый соус не люблю! И порежьте на 4 больших куска!",
			"Йоу! Мы всем классом скинулись на перекус! Сделайте пиццу с колбасой и сыром, но без томатного соуса, и на 4 огромных куска!"
		],
		"riddle_text": "Привет! Ура, большая перемена! У меня как раз есть карманные деньги. Мне пиццу с сыром и колбаской, но без соуса — я кислый соус не люблю! И порежьте на 4 больших куска!",
		"plain_text": "Школьник: обычное тесто, сыр, колбаса (18 шт). БЕЗ СОУСА! Нарезать на 4 куска.",
		"dough_type": &"white",
		"needs_sauce": false,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 4,
		"desired_bake": "normal",
		"base_price": 13,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"cheese", &"sausage"]
	},
	{
		# Добрая бабушка
		"recipe_id": "char_grandma_wheat",
		"customer_id": &"grandma",
		"dialogues": [
			"Здравствуй, милый! Доктора советуют мне темный хлебушек для здоровья. Приготовь мне мягкую сырную пиццу на пшеничном тесте, порадуй старушку.",
			"Добрый день, внучек! Сделай мне душистую сырную пиццу на полезном пшеничном тесте, чтобы мягкая и нежная была."
		],
		"riddle_text": "Здравствуй, милый! Доктора советуют мне темный хлебушек для здоровья. Приготовь мне мягкую сырную пиццу на пшеничном тесте, порадуй старушку.",
		"plain_text": "Бабушка просит: пшеничное темное тесто, соус, сыр. Нарезать на 6 кусочков, обычная прожарка.",
		"dough_type": &"wheat",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 12,
		"max_tip": 5,
		"required_ingredients": [&"dough_wheat", &"sauce", &"cheese"]
	},
	{
		# Скейтер в зеленом худи
		"recipe_id": "char_skater_four",
		"customer_id": &"skater",
		"dialogues": [
			"Йоу, салют! Мы с ребятами на рампе укатали все силы, нужен мощный заряд энергии. Мясную пиццу с колбасой и сыром, и порежь на 4 больших слайса, чтобы на ходу есть!",
			"Здорово! Накатались до упаду, живот прилип к спине! Мясную сытную пиццу с колбасой и сыром, на 4 широких куска!"
		],
		"riddle_text": "Йоу, салют! Мы с ребятами на рампе укатали все силы, нужен мощный заряд энергии. Мясную пиццу с колбасой и сыром, и порежь на 4 больших слайса, чтобы на ходу есть!",
		"plain_text": "Скейтер: обычное тесто, соус, сыр, колбаса (18 шт). Нарезать на 4 куска.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"sausage", "ideal_count": 18}],
		"desired_cut": 4,
		"desired_bake": "normal",
		"base_price": 14,
		"max_tip": 5,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage"]
	},
	{
		# Деловой клиент
		"recipe_id": "char_business_fast",
		"customer_id": &"business",
		"dialogues": [
			"Добрый день. У меня перерыв между встречами ровно десять минут. Приготовьте легкую сырную пиццу на полезном пшеничном тесте, аккуратно на 6 кусочков.",
			"Здравствуйте. Времени в обрез, деловой звонок через четверть часа. Одну сырную пиццу на пшеничной основе, пожалуйста."
		],
		"riddle_text": "Добрый день. У меня перерыв между встречами ровно десять минут. Приготовьте легкую сырную пиццу на полезном пшеничном тесте, аккуратно на 6 кусочков.",
		"plain_text": "Деловой клиент: пшеничное тесто, соус, сыр. Нарезать ровно на 6 кусочков.",
		"dough_type": &"wheat",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 13,
		"max_tip": 6,
		"required_ingredients": [&"dough_wheat", &"sauce", &"cheese"]
	},

	# =========================================================================
	# 3. ОТКРЫВАЕМЫЕ РЕЦЕПТЫ (появляются после покупки ингредиентов в магазине)
	# =========================================================================
	{
		"recipe_id": "mushroom_simple",
		"customer_id": &"regular",
		"dialogues": [
			"Обожаю этот неповторимый аромат лесных грибов! Сделайте мне пиццу со свежими грибочками на сыре и соусе.",
			"Добрый день! Хочется чего-то легкого и ароматного. Грибная пицца сегодня подойдет идеально!"
		],
		"riddle_text": "Обожаю этот неповторимый аромат лесных грибов! Сделайте мне пиццу со свежими грибочками на сыре и соусе.",
		"plain_text": "Обычное тесто, соус, сыр и грибы (18 шт). Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"mushroom", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 15,
		"max_tip": 6,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"mushroom"]
	},
	{
		"recipe_id": "sausage_mushroom_combo",
		"customer_id": &"regular",
		"dialogues": [
			"Сегодня хочется королевского комбо: сочная сытная колбаска и нежные грибочки на сырной основе!",
			"Посоветуйте что-нибудь насыщенное. Мясо с грибами на томатном соусе и сыре — то, о чем я мечтал целый день!"
		],
		"riddle_text": "Сегодня хочется королевского комбо: сочная сытная колбаска и нежные грибочки на сырной основе!",
		"plain_text": "Обычное тесто, соус, сыр, колбаса (12 шт) и грибы (12 шт). Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [
			{"type": &"sausage", "ideal_count": 12},
			{"type": &"mushroom", "ideal_count": 12}
		],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 18,
		"max_tip": 7,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"sausage", &"mushroom"]
	},
	{
		"recipe_id": "olive_mediterranean",
		"customer_id": &"regular",
		"dialogues": [
			"Навевает приятные воспоминания об отпуске на Средиземном море... Пиццу с сочными оливками на пшеничном тесте, пожалуйста!",
			"Здравствуйте! Обожаю пикантный солоноватый вкус черных оливок. Добавьте оливки на полезное пшеничное тесто с сыром."
		],
		"riddle_text": "Навевает приятные воспоминания об отпуске на Средиземном море... Пиццу с сочными оливками на пшеничном тесте, пожалуйста!",
		"plain_text": "Пшеничное тесто, соус, сыр, оливки (18 шт). Нарезать на 6 кусочков.",
		"dough_type": &"wheat",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"olive", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 16,
		"max_tip": 6,
		"required_ingredients": [&"dough_wheat", &"sauce", &"cheese", &"olive"]
	},
	{
		"recipe_id": "bacon_meat_simple",
		"customer_id": &"regular",
		"dialogues": [
			"Этот манящий запах поджаристого бекона ни с чем не сравнить! Пиццу с хрустящим беконом, соусом и сыром, пожалуйста!",
			"Сегодня я заслужил сытную награду! Приготовьте мне пиццу с щедрым слоем аппетитного бекона."
		],
		"riddle_text": "Этот манящий запах поджаристого бекона ни с чем не сравнить! Пиццу с хрустящим беконом, соусом и сыром, пожалуйста!",
		"plain_text": "Обычное тесто, соус, сыр, бекон (18 шт). Нарезать на 6 кусочков.",
		"dough_type": &"white",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [{"type": &"bacon", "ideal_count": 18}],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 19,
		"max_tip": 7,
		"required_ingredients": [&"dough_white", &"sauce", &"cheese", &"bacon"]
	},
	{
		"recipe_id": "onion_sausage_simple",
		"customer_id": &"regular",
		"dialogues": [
			"Сладкий лучок великолепно подчеркивает вкус колбасы! Сделайте пиццу с лучком и колбаской на темном пшеничном тесте.",
			"Добрый день! Хочется пикантного сочетания золотистого лука и пряной колбаски на сыре. На пшеничном тесте, пожалуйста!"
		],
		"riddle_text": "Сладкий лучок великолепно подчеркивает вкус колбасы! Сделайте пиццу с лучком и колбаской на темном пшеничном тесте.",
		"plain_text": "Пшеничное тесто, соус, сыр, лук (12 шт) и колбаса (12 шт). Нарезать на 6 кусочков.",
		"dough_type": &"wheat",
		"needs_sauce": true,
		"needs_cheese": true,
		"toppings": [
			{"type": &"sausage", "ideal_count": 12},
			{"type": &"onion", "ideal_count": 12}
		],
		"desired_cut": 6,
		"desired_bake": "normal",
		"base_price": 17,
		"max_tip": 6,
		"required_ingredients": [&"dough_wheat", &"sauce", &"cheese", &"sausage", &"onion"]
	}
]


## Выбрать случайный рецепт из тех, ингредиенты для которых доступны игроку
static func get_random_order(_day_number: int, unlocked: Dictionary) -> Dictionary:
	var valid_recipes: Array[Dictionary] = []

	for recipe: Dictionary in ALL_RECIPES:
		var reqs: Array = recipe.get("required_ingredients", [])
		var can_make: bool = true
		for req: StringName in reqs:
			if not unlocked.get(req, false):
				can_make = false
				break
		if can_make:
			valid_recipes.append(recipe)

	var selected: Dictionary
	if valid_recipes.is_empty():
		selected = ALL_RECIPES[0].duplicate(true)
	else:
		selected = valid_recipes[randi() % valid_recipes.size()].duplicate(true)

	# Выбираем случайную живую реплику диалога
	var dialogues: Array = selected.get("dialogues", [])
	if not dialogues.is_empty():
		selected["riddle_text"] = dialogues[randi() % dialogues.size()]

	return selected


## Оценить пиццу игрока по отношению к заказу
static func validate_pizza(pizza: PizzaData, order: Dictionary) -> Dictionary:
	var issues: Array[String] = []
	var compliment: String = ""

	if pizza == null or not pizza.has_dough:
		return {
			"score": 0.0,
			"issues": ["Вы мне воздух продать пытаетесь?! Где вообще тесто?!"],
			"compliment": "",
			"payment": 0.0,
			"tip": 0.0
		}

	# 1. Проверка типа теста
	var dough_score: float = 1.0
	var req_dough: StringName = order.get("dough_type", &"white")
	if pizza.dough_type != req_dough:
		dough_score = 0.3
		var req_name: String = "пшеничном" if req_dough == &"wheat" else "обычном"
		issues.append("Я просил пиццу на %s тесте, а это что за мука?!" % req_name)

	# 2. Проверка соуса
	var sauce_score: float = 1.0
	var req_sauce: bool = order.get("needs_sauce", true)
	if req_sauce and not pizza.has_sauce:
		sauce_score = 0.1
		var sauce_errs: Array[String] = [
			"В пустыне Сахара и то больше влаги! Вы забыли томатный соус!",
			"Сухо, как на лекции по термодинамике! Где томатный соус?!"
		]
		issues.append(sauce_errs[randi() % sauce_errs.size()])
	elif not req_sauce and pizza.has_sauce:
		sauce_score = 0.3
		if order.get("recipe_id", "") == "riddle_dietary":
			issues.append("Какая же это диетическая пицца?! Вы залили её томатным соусом! Мой тренер будет в ярости!")
		else:
			var sauce_errs: Array[String] = [
				"Я же просил БЕЗ соуса! Откуда здесь это красное озеро?!",
				"Моя изжога передает вам пламенный привет! Зачем вы налили соус?!"
			]
			issues.append(sauce_errs[randi() % sauce_errs.size()])

	# 3. Проверка сыра
	var cheese_score: float = 1.0
	var req_cheese: bool = order.get("needs_cheese", true)
	if req_cheese and not pizza.has_cheese:
		cheese_score = 0.1
		var cheese_errs: Array[String] = [
			"Пицца без сыра — это как день рождения без торта! Где мой сыр?!",
			"Где сыр? Мыши на кухне его сожрали до того, как вы собрали заказ?!"
		]
		issues.append(cheese_errs[randi() % cheese_errs.size()])
	elif not req_cheese and pizza.has_cheese:
		cheese_score = 0.3
		var cheese_errs: Array[String] = [
			"Я же просил БЕЗ сыра! Вы хотите, чтобы меня раздуло от лактозы?!",
			"Зачем тут сыр?! Я же ясно просил оставить пиццу без молочки!"
		]
		issues.append(cheese_errs[randi() % cheese_errs.size()])

	# 4. Проверка начинок (пепперони, смайлик, инь-янь и др.)
	var toppings_score: float = 1.0
	var actual_counts: Dictionary = {}
	for item: Dictionary in pizza.toppings:
		var t_type: StringName = item.get("type", &"")
		if t_type == &"pepperoni":
			t_type = &"sausage"
		actual_counts[t_type] = actual_counts.get(t_type, 0) + 1

	if order.get("is_smiley", false):
		# Специальная проверка загадки «Сделай так, чтобы пицца мне улыбнулась»
		var eyes_left: int = 0
		var eyes_right: int = 0
		var mouth_count: int = 0
		var total_pep: int = 0

		for item: Dictionary in pizza.toppings:
			var t_type: StringName = item.get("type", &"")
			if t_type == &"sausage" or t_type == &"pepperoni":
				total_pep += 1
				var pos: Vector2 = item.get("position", Vector2.ZERO)
				if pos.y < -10.0:
					if pos.x < -10.0:
						eyes_left += 1
					elif pos.x > 10.0:
						eyes_right += 1
				elif pos.y > 5.0:
					mouth_count += 1

		if total_pep < 4:
			toppings_score = 0.2
			issues.append("Слишком мало пепперони для смайлика! Где глаза и улыбка?!")
		elif eyes_left < 1 or eyes_right < 1:
			toppings_score = 0.35
			issues.append("У вашего смайлика нет глаз! Пицца смотрит на меня с осуждением!")
		elif mouth_count < 2:
			toppings_score = 0.35
			issues.append("Она мне не улыбается! Где дуга-улыбка из пепперони?!")
		else:
			toppings_score = 1.0

	elif order.get("is_yin_yang", false):
		# Специальная проверка загадки «Хочу Инь-Янь» (половина с сыром, половина с пепперони)
		var left_count: int = 0
		var right_count: int = 0
		var top_count: int = 0
		var bottom_count: int = 0
		var total_pep: int = 0

		for item: Dictionary in pizza.toppings:
			var t_type: StringName = item.get("type", &"")
			if t_type == &"sausage" or t_type == &"pepperoni":
				total_pep += 1
				var pos: Vector2 = item.get("position", Vector2.ZERO)
				if pos.x < -10.0:
					left_count += 1
				elif pos.x > 10.0:
					right_count += 1

				if pos.y < -10.0:
					top_count += 1
				elif pos.y > 10.0:
					bottom_count += 1

		var is_vert_split: bool = (left_count >= 4 and right_count <= 1) or (right_count >= 4 and left_count <= 1)
		var is_horiz_split: bool = (top_count >= 4 and bottom_count <= 1) or (bottom_count >= 4 and top_count <= 1)

		if total_pep < 4:
			toppings_score = 0.25
			issues.append("Слишком мало пепперони! На половине пиццы должен быть щедрый слой колбасы.")
		elif is_vert_split or is_horiz_split:
			toppings_score = 1.0
		else:
			toppings_score = 0.3
			issues.append("Где гармония Инь-Янь?! Пепперони рассыпана повсюду, а должна быть строго на одной половине!")

	else:
		# Обычная проверка списка начинок
		var req_toppings: Array = order.get("toppings", [])

		for req_item: Dictionary in req_toppings:
			var t_type: StringName = req_item.get("type", &"")
			if t_type == &"pepperoni":
				t_type = &"sausage"
			var ideal: int = req_item.get("ideal_count", 18)
			var actual: int = actual_counts.get(t_type, 0)
			var t_name: String = INGREDIENT_NAMES_RU.get(t_type, String(t_type))

			if actual == 0:
				toppings_score -= 0.4
				if t_type == &"sausage":
					var pep_errs: Array[String] = [
						"А пепперони где?! Вы что, сами её по дороге в коробку склевали?!",
						"Где мясо?! Я вижу сыр, но где обещанная острая колбаска?!"
					]
					issues.append(pep_errs[randi() % pep_errs.size()])
				else:
					issues.append("В пицце совсем нет ингредиента: %s!" % t_name)
			elif actual < int(float(ideal) * 0.65):
				toppings_score -= 0.15
				issues.append("Слишком мало начинки: %s (%d из %d)!" % [t_name, actual, ideal])
			elif actual > int(float(ideal) * 1.5):
				toppings_score -= 0.1
				issues.append("Слишком много начинки: %s (%d шт)!" % [t_name, actual])

		for t_type: StringName in actual_counts.keys():
			var is_required: bool = false
			for req_item: Dictionary in req_toppings:
				var req_t: StringName = req_item.get("type", &"")
				if req_t == &"pepperoni":
					req_t = &"sausage"
				if req_t == t_type:
					is_required = true
					break
			if not is_required:
				toppings_score -= 0.25
				if t_type == &"sausage":
					if order.get("recipe_id", "") == "riddle_dietary":
						issues.append("Колбаса на диетической пицце?! Прощай, фигура и абонемент в зал!")
					else:
						var pep_unwanted: Array[String] = [
							"Я просил БЕЗ мяса! Зачем вы положили сюда колбасу?!",
							"Колбаса на чисто сырной пицце?! Моё вегетарианское сердце разбито!"
						]
						issues.append(pep_unwanted[randi() % pep_unwanted.size()])
				else:
					var t_name: String = INGREDIENT_NAMES_RU.get(t_type, String(t_type))
					issues.append("Лишний ингредиент: %s! Я этого не заказывал." % t_name)

	toppings_score = clampf(toppings_score, 0.0, 1.0)

	# 5. Проверка выпечки
	var bake_score: float = 1.0
	var req_bake: String = order.get("desired_bake", "normal")
	if req_bake == "well_done":
		if pizza.bake_stage < 2:
			bake_score = 0.5
			issues.append("Я же просил запечь до хрустящей корочки (well-done)! Где аппетитный хруст?!")
	else:
		if pizza.bake_stage == 0:
			bake_score = 0.2
			var raw_errs: Array[String] = [
				"Она же ещё хрюкает! Вы её вообще в печь клали?!",
				"Тесто холодное и склизкое! Я просил испечь пиццу, а не дать мне пластилин!",
				"Она настолько сырая, что шевелится и пытается уползти с тарелки!"
			]
			issues.append(raw_errs[randi() % raw_errs.size()])
		elif pizza.bake_stage >= 3:
			bake_score = 0.2
			var burnt_errs: Array[String] = [
				"Ты этим гвозди забивать собрался?!",
				"Это не пицца, это кусок антрацита! Мои зубы мне ещё пригодятся!",
				"Она чернее моей кредитной истории... Я не буду это есть!",
				"Вы её в жерло вулкана роняли?! Ей можно мангал разжигать!"
			]
			issues.append(burnt_errs[randi() % burnt_errs.size()])

	# 6. Проверка нарезки
	var cut_score: float = 1.0
	var req_cut: int = order.get("desired_cut", 6)
	var actual_slices: int = pizza.slice_count

	if req_cut == 0:
		if actual_slices > 0:
			cut_score = 0.5
			issues.append("Я же просил НЕ РЕЗАТЬ! Зачем вы её покромсали на куски?!")
	else:
		if actual_slices == 0:
			cut_score = 0.4
			var nocut_errs: Array[String] = [
				"И как мне это есть, целиком сворачивать в гигантскую шаурму?! Нарезать забыли!",
				"Пицца совсем не нарезана! Зубами отрывать предлагаете?!"
			]
			issues.append(nocut_errs[randi() % nocut_errs.size()])
		elif actual_slices != req_cut:
			cut_score = 0.7
			issues.append("Неправильная нарезка: %d кусков вместо %d! Вы геометрию в школе прогуливали?!" % [actual_slices, req_cut])

	# 7. Итоговая оценка качества (0.0 - 1.0)
	var has_missing_ingredient: bool = false
	if req_sauce and not pizza.has_sauce:
		has_missing_ingredient = true
	if req_cheese and not pizza.has_cheese:
		has_missing_ingredient = true
	if order.get("is_smiley", false) or order.get("is_yin_yang", false):
		if toppings_score < 0.8:
			has_missing_ingredient = true
	else:
		for req_item: Dictionary in order.get("toppings", []):
			var t_type: StringName = req_item.get("type", &"")
			if t_type == &"pepperoni":
				t_type = &"sausage"
			if actual_counts.get(t_type, 0) == 0:
				has_missing_ingredient = true

	# Диетическая пицца не должна иметь соуса или колбасы
	if order.get("recipe_id", "") == "riddle_dietary":
		if pizza.has_sauce or actual_counts.get(&"sausage", 0) > 0:
			has_missing_ingredient = true

	var final_score: float = (
		dough_score * 0.20 +
		sauce_score * 0.20 +
		cheese_score * 0.25 +
		toppings_score * 0.20 +
		bake_score * 0.08 +
		cut_score * 0.07
	)

	if has_missing_ingredient:
		final_score = minf(final_score, 0.38)

	final_score = clampf(final_score, 0.0, 1.0)

	# Комплименты при безупречном исполнении
	if final_score >= 0.85 and issues.is_empty():
		var praises: Array[String] = [
			"Божественно! Сыр тянется до Луны, а пепперони хрустит идеально!",
			"Это лучшая пицца в моей жизни! Передайте повару золотую медаль!",
			"У меня слёзы счастья! Вы настоящий маэстро теста и соуса!",
			"Идеально! Вкус просто взрывной, я расскажу о вашей пиццерии всем друзьям!"
		]
		compliment = praises[randi() % praises.size()]

	var base_price: int = order.get("base_price", 10)
	var max_tip: int = order.get("max_tip", 4)

	var payment: float = 0.0
	var tip: float = 0.0

	if final_score >= 0.5:
		payment = float(base_price)
		tip = float(max_tip) * ((final_score - 0.5) / 0.5)
	else:
		payment = float(base_price) * (final_score / 0.5)
		tip = 0.0

	return {
		"score": final_score,
		"issues": issues,
		"compliment": compliment,
		"payment": snappedf(payment, 0.01),
		"tip": snappedf(tip, 0.01)
	}
