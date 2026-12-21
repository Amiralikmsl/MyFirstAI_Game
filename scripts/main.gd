extends Node3D
## Game controller: owns the save profile and runs the menu, garage, settings,
## pause, driving and game-over flow. Connects the road pool, traffic pool,
## player car, chase camera, HUD, audio, effects and backdrop.

enum State { MENU, PLAYING, PAUSED, GAME_OVER }

const CRASH_OVERLAY_DELAY := 0.95

@onready var road_manager: RoadManager = $RoadManager
@onready var traffic_manager: TrafficManager = $TrafficManager
@onready var player: PlayerCar = $PlayerCar
@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var hud: GameHud = $HUD
@onready var backdrop: Backdrop = $Backdrop
@onready var effects: Effects = $Effects
@onready var audio_mgr: AudioManager = $AudioManager

var save: SaveData
var state: int = State.MENU
var score := 0.0
var distance := 0.0
var best_score := 0
var difficulty := 0.0
var run_coins := 0

var _crash_timer := 0.0
var _run_is_new_best := false
var _best_dirty := false
var _player_stats: Dictionary = {}
var _displayed_car := ""
var _displayed_color := Color(-1, -1, -1)


func _ready() -> void:
	Engine.max_fps = 60
	save = SaveData.new()
	best_score = save.best_score
	_setup_lighting()
	hud.bind_save(save)
	hud.start_pressed.connect(_start_run)
	hud.retry_pressed.connect(_start_run)
	hud.menu_pressed.connect(_on_menu_pressed)
	hud.garage_pressed.connect(_open_garage)
	hud.settings_pressed.connect(_open_settings)
	hud.pause_pressed.connect(_pause_game)
	hud.camera_pressed.connect(_on_camera_pressed)
	hud.headlights_toggled.connect(_on_headlights_toggled)
	hud.resume_pressed.connect(_resume_game)
	hud.restart_pressed.connect(_start_run)
	hud.garage_changed.connect(_on_garage_changed)
	hud.settings_changed.connect(_apply_settings)
	hud.ui_click.connect(audio_mgr.play_click)
	hud.garage_closed.connect(_on_garage_closed)
	hud.settings_closed.connect(_on_settings_closed)
	traffic_manager.player_crashed.connect(_on_player_crashed)
	traffic_manager.car_overtaken.connect(_on_car_overtaken)
	_apply_settings()
	_apply_selected_car(true)
	_enter_menu()


# --- Lighting: bright, colourful daytime highway --------------------------

func _setup_lighting() -> void:
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null:
		we = WorldEnvironment.new()
		we.name = "WorldEnvironment"
		add_child(we)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.42, 0.86)
	sky_mat.sky_horizon_color = Color(0.78, 0.89, 0.99)
	sky_mat.sky_curve = 0.11
	sky_mat.ground_bottom_color = Color(0.32, 0.41, 0.34)
	sky_mat.ground_horizon_color = Color(0.78, 0.89, 0.99)
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 26.0
	sky_mat.sun_curve = 0.1
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.08
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.0
	# Slight colour grade: a touch more contrast and saturation.
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.86, 0.97)
	env.fog_light_energy = 1.0
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.12
	env.fog_aerial_perspective = 0.4
	we.environment = env
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun != null:
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.7
		sun.rotation_degrees = Vector3(-50.0, -34.0, 0.0)
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 110.0
		sun.directional_shadow_split_1 = 0.3
		sun.directional_shadow_blend_splits = true
		sun.directional_shadow_fade_start = 0.85
		sun.shadow_bias = 0.05
		sun.shadow_normal_bias = 1.6
		sun.shadow_blur = 1.3


# --- Car / settings application ------------------------------------------

func _apply_settings() -> void:
	audio_mgr.set_volumes(save.music_volume, save.sfx_volume)
	player.steering_sensitivity = save.steer_sensitivity


func _apply_selected_car(force := false) -> void:
	var id := save.selected
	var color := save.current_color(id)
	_player_stats = save.effective_stats(id)
	_player_stats["id"] = id
	if force or id != _displayed_car or color != _displayed_color:
		player.set_car(id, color)
		_displayed_car = id
		_displayed_color = color
	player.apply_stats(_player_stats)
	player.steering_sensitivity = save.steer_sensitivity


func _on_garage_changed(_car_id: String, _color: Color) -> void:
	# Save data was already updated by the HUD; refresh the world car.
	_apply_selected_car()
	_apply_settings()
	hud.set_runtime(score, distance, player.speed, save.best_score, -1, player.rpm_ratio(), player.gear)


# --- State transitions ---------------------------------------------------

func _persist_best() -> void:
	if _best_dirty and save != null:
		_best_dirty = false
		save.save_data()


func _on_camera_pressed() -> void:
	chase_camera.next_view()


func _on_headlights_toggled(on: bool) -> void:
	player.set_headlights(on)


func _enter_menu() -> void:
	_persist_best()
	state = State.MENU
	score = 0.0
	distance = 0.0
	difficulty = 0.0
	run_coins = 0
	_run_is_new_best = false
	_crash_timer = 0.0
	_apply_selected_car()
	player.set_process(true)
	player.max_speed = float(_player_stats["vmax"])
	player.reset(0.0, GameConfig.lane_x(1))
	chase_camera.reset_view()
	road_manager.reset_around(0.0)
	traffic_manager.reset(road_manager.get_front_z(), 0.0)
	hud.show_pause(false)
	hud.show_garage(false)
	hud.show_settings(false)
	hud.show_game_over(false)
	hud.show_menu(true)
	hud.set_playing(false)
	hud.set_runtime(0.0, 0.0, 0.0, save.best_score, save.coins, 0.0, 1)
	audio_mgr.update_engine(900.0, 0.0, false)
	audio_mgr.update_tire(0.0, false)


func _start_run() -> void:
	state = State.PLAYING
	score = 0.0
	distance = 0.0
	difficulty = 0.0
	run_coins = 0
	_run_is_new_best = false
	_crash_timer = 0.0
	_apply_selected_car()
	player.set_process(true)
	player.max_speed = float(_player_stats["vmax"])
	player.reset(GameConfig.PLAYER_START_SPEED, GameConfig.lane_x(1))
	road_manager.reset_around(0.0)
	traffic_manager.reset(road_manager.get_front_z(), 0.0)
	chase_camera.reset_view()
	state = State.PLAYING
	player.controls_enabled = true
	hud.show_menu(false)
	hud.show_garage(false)
	hud.show_settings(false)
	hud.show_pause(false)
	hud.show_game_over(false)
	hud.set_playing(true)


func _pause_game() -> void:
	if state != State.PLAYING:
		return
	_persist_best()
	state = State.PAUSED
	player.set_process(false)
	hud.show_pause(true)
	hud.set_playing(false)
	audio_mgr.update_engine(900.0, 0.0, false)
	audio_mgr.update_tire(0.0, false)


func _resume_game() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	player.set_process(true)
	hud.show_pause(false)
	hud.set_playing(true)


func _on_menu_pressed() -> void:
	_enter_menu()


func _open_garage() -> void:
	if state == State.PLAYING or state == State.PAUSED:
		return
	if hud.pause_visible():
		hud.show_pause(false)
	_enter_menu()
	hud.show_menu(false)
	hud.show_garage(true)


func _on_garage_closed() -> void:
	state = State.MENU
	hud.show_garage(false)
	hud.show_menu(true)


func _open_settings() -> void:
	if state != State.MENU or hud.garage_visible():
		return
	hud.show_menu(false)
	hud.show_settings(true)


func _on_settings_closed() -> void:
	state = State.MENU
	hud.show_settings(false)
	hud.show_menu(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if state == State.PLAYING:
			_pause_game()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_persist_best()


# --- Frame update ---------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	player.touch_steer = hud.steer_axis
	player.touch_gas = hud.gas_held
	player.touch_brake = hud.brake_held
	player.touch_handbrake = hud.handbrake_held
	audio_mgr.update_horn(hud.horn_held and state == State.PLAYING)
	road_manager.update_player(player.position.z)
	backdrop.follow(player.position.z)
	match state:
		State.PLAYING:
			difficulty = clampf(distance / GameConfig.DIFFICULTY_DISTANCE, 0.0, 1.0)
			player.max_speed = float(_player_stats["vmax"]) + GameConfig.PLAYER_MAX_SPEED_GAIN * difficulty
			var forward_speed := maxf(player.speed, 0.0)
			distance += forward_speed * delta
			score += forward_speed * delta * (1.0 + 0.35 * difficulty)
			# Live best score: shown as RECORD during the run and saved permanently
			# on crash, pause, menu, focus loss or app close.
			if int(score) > best_score:
				best_score = int(score)
				save.best_score = best_score
				_run_is_new_best = true
				_best_dirty = true
			traffic_manager.update(delta, player, road_manager.get_front_z(), difficulty, true)
			audio_mgr.update_engine(player.rpm, player.throttle, true)
			audio_mgr.update_tire(player.slip_amount, true)
		State.PAUSED:
			pass
		State.GAME_OVER:
			traffic_manager.update(delta, player, road_manager.get_front_z(), difficulty, false)
			audio_mgr.update_engine(900.0, 0.0, false)
			audio_mgr.update_tire(0.0, false)
			_crash_timer -= delta
			if _crash_timer <= 0.0 and not hud.game_over_visible():
				hud.show_game_over(true, score, distance, save.best_score, _run_is_new_best, run_coins)
		State.MENU:
			traffic_manager.update(delta, player, road_manager.get_front_z(), 0.0, false)
			audio_mgr.update_engine(900.0, 0.0, false)
			audio_mgr.update_tire(0.0, false)
	hud.set_runtime(score, distance, player.speed, save.best_score, -1, player.rpm_ratio(), player.gear)


# --- Gameplay events ------------------------------------------------------

func _on_player_crashed(_car: TrafficCar, info: Dictionary) -> void:
	if state != State.PLAYING:
		return
	state = State.GAME_OVER
	_crash_timer = CRASH_OVERLAY_DELAY
	player.crashed = true
	player.controls_enabled = false
	var strength := float(info.get("strength", 8.0))
	chase_camera.shake(clampf(0.35 + strength * 0.035, 0.35, 1.15))
	effects.crash(info.get("point", player.position + Vector3(0, 0.6, -2.0)), strength)
	audio_mgr.play_crash(strength)
	hud.set_playing(false)
	# Coins and best score are saved right away.
	run_coins = int(score * GameConfig.COINS_PER_SCORE)
	save.add_coins(run_coins)
	if int(score) > save.best_score:
		save.best_score = int(score)
		_run_is_new_best = true
	if _best_dirty:
		_best_dirty = false
		save.save_data()
	best_score = save.best_score


func _on_car_overtaken(points: int, near_miss: bool) -> void:
	if state != State.PLAYING:
		return
	score += float(points)
	hud.show_bonus(points, near_miss)
	if near_miss:
		audio_mgr.play_bonus()
