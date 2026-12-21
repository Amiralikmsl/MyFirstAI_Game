extends Node3D
## Game controller: runs the menu, the run and the game-over flow.
## Connects the road pool, the traffic pool, the player car, the chase
## camera and the HUD.

enum State { MENU, PLAYING, GAME_OVER }

const CRASH_OVERLAY_DELAY := 0.85

@onready var road_manager: RoadManager = $RoadManager
@onready var traffic_manager: TrafficManager = $TrafficManager
@onready var player: PlayerCar = $PlayerCar
@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var hud: GameHud = $HUD

var state: int = State.MENU
var score := 0.0
var distance := 0.0
var best_score := 0
var difficulty := 0.0
var _crash_timer := 0.0
var _run_is_new_best := false


func _ready() -> void:
	Engine.max_fps = 60
	best_score = _load_best_score()
	hud.start_pressed.connect(_start_run)
	hud.retry_pressed.connect(_start_run)
	hud.menu_pressed.connect(_enter_menu)
	traffic_manager.car_overtaken.connect(_on_car_overtaken)
	traffic_manager.car_crashed.connect(_on_car_crashed)
	_enter_menu()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	# Touch input from the HUD reaches the car.
	player.touch_steer = hud.steer_axis
	player.touch_gas = hud.gas_held
	player.touch_brake = hud.brake_held

	road_manager.update_player(player.position.z)
	match state:
		State.PLAYING:
			difficulty = clampf(distance / GameConfig.DIFFICULTY_DISTANCE, 0.0, 1.0)
			player.max_speed = GameConfig.PLAYER_BASE_MAX_SPEED + GameConfig.PLAYER_MAX_SPEED_GAIN * difficulty
			distance += player.speed * delta
			score += player.speed * delta * (1.0 + 0.35 * difficulty)
			traffic_manager.update(delta, player.position, road_manager.get_front_z(), difficulty, true)
		State.GAME_OVER:
			traffic_manager.update(delta, player.position, road_manager.get_front_z(), difficulty, false)
			_crash_timer -= delta
			if _crash_timer <= 0.0 and not hud.game_over_visible():
				hud.show_game_over(true, score, distance, best_score, _run_is_new_best)
		State.MENU:
			traffic_manager.update(delta, player.position, road_manager.get_front_z(), 0.0, false)
	hud.set_runtime(score, distance, player.speed, best_score)


func _enter_menu() -> void:
	state = State.MENU
	score = 0.0
	distance = 0.0
	difficulty = 0.0
	_run_is_new_best = false
	player.max_speed = GameConfig.PLAYER_BASE_MAX_SPEED
	player.reset(0.0, GameConfig.lane_x(1))
	road_manager.reset_around(0.0)
	traffic_manager.reset(road_manager.get_front_z(), 0.0)
	hud.show_game_over(false)
	hud.show_menu(true)
	hud.set_playing(false)
	hud.set_runtime(0.0, 0.0, 0.0, best_score)


func _start_run() -> void:
	score = 0.0
	distance = 0.0
	difficulty = 0.0
	_run_is_new_best = false
	player.max_speed = GameConfig.PLAYER_BASE_MAX_SPEED
	player.reset(GameConfig.PLAYER_START_SPEED, GameConfig.lane_x(1))
	road_manager.reset_around(0.0)
	traffic_manager.reset(road_manager.get_front_z(), 0.0)
	state = State.PLAYING
	player.controls_enabled = true
	hud.show_menu(false)
	hud.show_game_over(false)
	hud.set_playing(true)


func _on_car_crashed(_car: TrafficCar) -> void:
	if state != State.PLAYING:
		return
	state = State.GAME_OVER
	_crash_timer = CRASH_OVERLAY_DELAY
	player.crashed = true
	player.controls_enabled = false
	chase_camera.shake(0.6)
	hud.set_playing(false)
	if int(score) > best_score:
		best_score = int(score)
		_run_is_new_best = true
		_save_best_score(best_score)


func _on_car_overtaken(points: int, near_miss: bool) -> void:
	if state != State.PLAYING:
		return
	score += float(points)
	hud.show_bonus(points, near_miss)


func _load_best_score() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(GameConfig.SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("score", "best", 0))


func _save_best_score(value: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", value)
	cfg.save(GameConfig.SAVE_PATH)
