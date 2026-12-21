class_name TrafficManager
extends Node3D
## Pool of traffic cars, spawning, recycling and collision checks.

signal car_crashed(car: TrafficCar)
signal car_overtaken(points: int, near_miss: bool)

@export var traffic_car_scene: PackedScene

# Fixed mix of car styles per pool slot: mostly cars, a few vans and trucks.
const POOL_STYLES: Array[int] = [
	CarVisuals.Style.SEDAN, CarVisuals.Style.HATCHBACK, CarVisuals.Style.SEDAN,
	CarVisuals.Style.VAN, CarVisuals.Style.SEDAN, CarVisuals.Style.TRUCK,
	CarVisuals.Style.HATCHBACK, CarVisuals.Style.SEDAN, CarVisuals.Style.VAN,
	CarVisuals.Style.SEDAN, CarVisuals.Style.TRUCK, CarVisuals.Style.HATCHBACK,
	CarVisuals.Style.SEDAN, CarVisuals.Style.VAN, CarVisuals.Style.SEDAN,
	CarVisuals.Style.HATCHBACK,
]

var _pool: Array[TrafficCar] = []
var _spawn_timer := 0.0
var _crash_reported := false


func _ready() -> void:
	for i in GameConfig.TRAFFIC_POOL_SIZE:
		var car: TrafficCar = traffic_car_scene.instantiate()
		car.name = "TrafficCar%02d" % i
		add_child(car)
		car.setup(POOL_STYLES[i % POOL_STYLES.size()])
		_pool.append(car)


## Returns every car to the pool and fills the road ahead with a first set.
## `front_z` is the Z of the front road edge, `player_z` the player's Z.
func reset(front_z: float, player_z: float) -> void:
	for car in _pool:
		car.deactivate()
	_spawn_timer = 0.5
	_crash_reported = false
	var deep_z := front_z + 30.0
	var near_z := player_z - 55.0
	for i in GameConfig.TRAFFIC_MIN_COUNT:
		var lane := randi() % GameConfig.LANE_COUNT
		var z := randf_range(deep_z, near_z)
		if not _is_lane_free(lane, z, 18.0, null):
			continue
		var car := _get_free_car()
		if car == null:
			break
		car.activate(lane, z, _random_traffic_speed(0.0), CarVisuals.random_color())


## Advances all active traffic cars. Call once per frame.
## When `playing` is false, crashes and overtakes are not reported (menu / game over).
func update(delta: float, player_pos: Vector3, front_z: float, difficulty: float, playing: bool) -> void:
	var active_count := 0
	for car in _pool:
		if not car.active:
			continue
		car.tick(delta)
		if car.position.z > player_pos.z + GameConfig.TRAFFIC_DESPAWN_BEHIND or car.position.z < front_z - 4.0:
			car.deactivate()
			continue
		active_count += 1
		if playing and not _crash_reported:
			_check_interaction(car, player_pos)
		_tick_lane_change(car, delta)

	_spawn_timer -= delta
	var target_count := int(round(lerpf(float(GameConfig.TRAFFIC_MIN_COUNT), float(GameConfig.TRAFFIC_MAX_COUNT), difficulty)))
	if _spawn_timer <= 0.0:
		_spawn_timer = lerpf(GameConfig.TRAFFIC_SPAWN_INTERVAL_START, GameConfig.TRAFFIC_SPAWN_INTERVAL_END, difficulty) * randf_range(0.75, 1.25)
		var deficit := target_count - active_count
		if deficit > 0:
			_try_spawn(front_z, difficulty)


func active_count() -> int:
	var count := 0
	for car in _pool:
		if car.active:
			count += 1
	return count


func _get_free_car() -> TrafficCar:
	for car in _pool:
		if not car.active:
			return car
	return null


func _random_traffic_speed(difficulty: float) -> float:
	var fast_chance := 0.18 + 0.15 * difficulty
	if randf() < fast_chance:
		return randf_range(lerpf(24.0, 29.0, difficulty), lerpf(30.0, GameConfig.TRAFFIC_SPEED_AT_MAX_DIFFICULTY, difficulty))
	return randf_range(GameConfig.TRAFFIC_MIN_SPEED, GameConfig.TRAFFIC_MAX_SPEED * lerpf(0.8, 1.15, difficulty))


func _try_spawn(front_z: float, difficulty: float) -> void:
	var spawn_z := front_z + GameConfig.TRAFFIC_SPAWN_AHEAD
	for attempt in 4:
		var lane := randi() % GameConfig.LANE_COUNT
		if not _is_lane_free(lane, spawn_z, GameConfig.TRAFFIC_SPAWN_GAP, null):
			continue
		var car := _get_free_car()
		if car == null:
			return
		car.activate(lane, spawn_z, _random_traffic_speed(difficulty), CarVisuals.random_color())
		return


func _is_lane_free(lane: int, z: float, gap: float, ignore_car: TrafficCar) -> bool:
	for car in _pool:
		if not car.active or car == ignore_car:
			continue
		var same_place := car.lane == lane or is_equal_approx(car.target_x, GameConfig.lane_x(lane))
		if same_place and absf(car.position.z - z) < gap:
			return false
	return true


func _check_interaction(car: TrafficCar, player_pos: Vector3) -> void:
	var dx := absf(car.position.x - player_pos.x)
	var dz := car.position.z - player_pos.z  # positive: the car is behind the player

	# Crash: the two boxes overlap in X and Z, with a little grace margin.
	var hit_x := dx < (car.half_width * 0.8 + GameConfig.PLAYER_HALF_WIDTH * 0.85)
	var hit_z := absf(dz) < (car.half_length + GameConfig.PLAYER_HALF_LENGTH) * 0.9
	if hit_x and hit_z:
		_crash_reported = true
		car_crashed.emit(car)
		return

	# Overtake: the player just passed the car.
	if not car.passed and dz > 0.0:
		car.passed = true
		var near_miss := dx < GameConfig.NEAR_MISS_GAP
		car_overtaken.emit(GameConfig.SCORE_NEAR_MISS if near_miss else GameConfig.SCORE_OVERTAKE, near_miss)


func _tick_lane_change(car: TrafficCar, delta: float) -> void:
	car.lane_change_cooldown -= delta
	if car.lane_change_cooldown > 0.0:
		return
	car.lane_change_cooldown = randf_range(4.0, 10.0)
	if randf() > 0.4:
		return
	var dir := -1 if randf() < 0.5 else 1
	var new_lane := car.lane + dir
	if new_lane < 0 or new_lane >= GameConfig.LANE_COUNT:
		return
	if not _is_lane_free(new_lane, car.position.z, GameConfig.TRAFFIC_LANE_CHANGE_GAP, car):
		return
	car.lane = new_lane
	car.target_x = GameConfig.lane_x(new_lane)
