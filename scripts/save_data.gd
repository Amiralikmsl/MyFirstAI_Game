class_name SaveData
extends RefCounted
## Persistent player profile: best score, coins, owned cars, paint colours,
## upgrades and audio / steering settings. Stored in user://traffic_racer.cfg.

var best_score := 0
var coins := 0
var owned: Array[String] = []
var selected := CarDatabase.STARTING_CAR
var paints: Dictionary = {}      # car id -> colour index
var upgrades: Dictionary = {}    # car id -> {engine, brakes, tires, handling}
var music_volume := 0.7
var sfx_volume := 0.8
var steer_sensitivity := 1.0

var _path := GameConfig.SAVE_PATH
var _autosave := true


func _init(path := GameConfig.SAVE_PATH, autosave := true) -> void:
	_path = path
	_autosave = autosave
	_reset_defaults()
	load_data()


func _reset_defaults() -> void:
	best_score = 0
	coins = 0
	owned = [CarDatabase.STARTING_CAR]
	selected = CarDatabase.STARTING_CAR
	paints = {}
	upgrades = {}
	music_volume = 0.7
	sfx_volume = 0.8
	steer_sensitivity = 1.0


func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_path) != OK:
		return
	best_score = int(cfg.get_value("score", "best", 0))
	coins = int(cfg.get_value("economy", "coins", 0))
	selected = str(cfg.get_value("economy", "selected", CarDatabase.STARTING_CAR))
	var saved_owned: Variant = cfg.get_value("economy", "owned", [CarDatabase.STARTING_CAR])
	owned = []
	if saved_owned is Array:
		for id in saved_owned:
			if CarDatabase.has_car(str(id)) and CarDatabase.is_iranian(str(id)):
				owned.append(str(id))
	if not owned.has(CarDatabase.STARTING_CAR):
		owned.append(CarDatabase.STARTING_CAR)
	if not owned.has(selected):
		selected = CarDatabase.STARTING_CAR
	paints = {}
	upgrades = {}
	for id in CarDatabase.CAR_ORDER:
		if cfg.has_section_key("garage", "paint_" + id):
			paints[id] = int(cfg.get_value("garage", "paint_" + id, 0))
		if cfg.has_section_key("garage", "upgrades_" + id):
			var up: Variant = cfg.get_value("garage", "upgrades_" + id, {})
			if up is Dictionary:
				upgrades[id] = _clean_upgrades(up)
	music_volume = clampf(float(cfg.get_value("audio", "music", 0.7)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 0.8)), 0.0, 1.0)
	steer_sensitivity = clampf(float(cfg.get_value("controls", "steer_sensitivity", 1.0)), 0.5, 1.5)


func save_data() -> void:
	if not _autosave:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", best_score)
	cfg.set_value("economy", "coins", coins)
	cfg.set_value("economy", "owned", owned)
	cfg.set_value("economy", "selected", selected)
	for id in CarDatabase.CAR_ORDER:
		if paints.has(id):
			cfg.set_value("garage", "paint_" + id, int(paints[id]))
		if upgrades.has(id):
			cfg.set_value("garage", "upgrades_" + id, upgrades[id])
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("controls", "steer_sensitivity", steer_sensitivity)
	cfg.save(_path)


static func _clean_upgrades(src: Dictionary) -> Dictionary:
	var out := {"engine": 0, "brakes": 0, "tires": 0, "handling": 0}
	for key in out.keys():
		out[key] = clampi(int(src.get(key, 0)), 0, CarDatabase.MAX_UPGRADE_LEVEL)
	return out


# --- Economy ------------------------------------------------------------

func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	save_data()


func can_afford(amount: int) -> bool:
	return coins >= amount


func is_owned(car_id: String) -> bool:
	return owned.has(car_id)


## Buys a car and selects it. Returns true on success.
func buy_car(car_id: String) -> bool:
	if not CarDatabase.has_car(car_id) or not CarDatabase.is_iranian(car_id):
		return false
	if is_owned(car_id):
		return true
	var price := int(CarDatabase.get_spec(car_id)["price"])
	if coins < price:
		return false
	coins -= price
	owned.append(car_id)
	selected = car_id
	save_data()
	return true


func select_car(car_id: String) -> bool:
	if not is_owned(car_id):
		return false
	selected = car_id
	save_data()
	return true


func paint_index(car_id: String) -> int:
	return posmod(int(paints.get(car_id, 0)), CarDatabase.color_count(car_id))


func set_paint(car_id: String, index: int) -> void:
	paints[car_id] = posmod(index, CarDatabase.color_count(car_id))
	save_data()


func current_color(car_id: String) -> Color:
	return CarDatabase.color_of(car_id, paint_index(car_id))


# --- Upgrades -----------------------------------------------------------

func car_upgrades(car_id: String) -> Dictionary:
	if not upgrades.has(car_id):
		upgrades[car_id] = {"engine": 0, "brakes": 0, "tires": 0, "handling": 0}
	return upgrades[car_id]


func upgrade_level(car_id: String, stat: String) -> int:
	return int(car_upgrades(car_id).get(stat, 0))


func upgrade_cost(car_id: String, stat: String) -> int:
	return CarDatabase.upgrade_cost(car_id, stat, upgrade_level(car_id, stat))


func buy_upgrade(car_id: String, stat: String) -> bool:
	if not is_owned(car_id):
		return false
	var cost := upgrade_cost(car_id, stat)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	car_upgrades(car_id)[stat] = upgrade_level(car_id, stat) + 1
	save_data()
	return true


func effective_stats(car_id: String) -> Dictionary:
	return CarDatabase.effective_stats(car_id, car_upgrades(car_id))


# --- Settings -----------------------------------------------------------

func set_audio(music: float, sfx: float) -> void:
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	save_data()


func set_steer_sensitivity(value: float) -> void:
	steer_sensitivity = clampf(value, 0.5, 1.5)
	save_data()
