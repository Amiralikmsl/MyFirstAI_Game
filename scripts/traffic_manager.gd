class_name TrafficManager
extends Node3D
## Pool of traffic vehicles with driving AI and physical collision response.
##
## Vehicles choose their own speeds, keep safe distances, change lanes when
## there is room, and never overlap. Collisions between the player and traffic
## use continuous (swept) oriented-box tests with impulse response, so cars
## cannot pass through each other even at top speed.

signal player_crashed(car: TrafficCar, info: Dictionary)
signal car_overtaken(points: int, near_miss: bool)

@export var traffic_car_scene: PackedScene

var _pool: Array[TrafficCar] = []
var _spawn_timer := 0.0
var _crash_reported := false
var _lane_change_count := 0
var _collision_count := 0


func _ready() -> void:
	process_priority = 0
	var kinds := CarDatabase.TRAFFIC_MIX
	for i in GameConfig.TRAFFIC_POOL_SIZE:
		var car: TrafficCar = traffic_car_scene.instantiate()
		car.name = "TrafficCar%02d" % i
		add_child(car)
		car.setup(kinds[i % kinds.size()])
		_pool.append(car)


## Returns every car to the pool and fills the road ahead with a first set.
func reset(front_z: float, player_z: float) -> void:
	for car in _pool:
		car.deactivate()
	_spawn_timer = 0.5
	_crash_reported = false
	var deep_z := front_z + 30.0
	var near_z := player_z - GameConfig.TRAFFIC_MIN_PLAYER_SPAWN_DISTANCE - 10.0
	for i in GameConfig.TRAFFIC_MIN_COUNT:
		for attempt in 4:
			var lane := randi() % GameConfig.LANE_COUNT
			var z := randf_range(deep_z, near_z)
			if not _is_lane_free(lane, z, 18.0, null):
				continue
			var car := _get_free_car()
			if car == null:
				break
			car.activate(lane, z, _random_traffic_speed(car.kind, 0.0), CarVisuals.random_color_for(car.kind))
			break


## Advances all traffic cars, runs their AI and resolves collisions.
## `player` is the PlayerCar; `playing` false suppresses new crash reports
## (menu / game over) while collisions still separate overlapping cars.
func update(delta: float, player: PlayerCar, front_z: float, difficulty: float, playing: bool) -> void:
	delta = maxf(delta, 0.0001)
	var player_pos2 := Vector2(player.position.x, player.position.z)
	var active_count := 0
	for car in _pool:
		if not car.active:
			continue
		if car.position.z > player.position.z + GameConfig.TRAFFIC_DESPAWN_BEHIND or car.position.z < front_z - 4.0:
			car.deactivate()
			continue
		active_count += 1
		_update_ai(car, delta, difficulty, player_pos2)
		car.tick(delta)

	_separate_traffic()
	_resolve_player_collisions(delta, player, playing)
	_report_overtakes(player_pos2, playing)

	_spawn_timer -= delta
	var target_count := int(round(lerpf(float(GameConfig.TRAFFIC_MIN_COUNT), float(GameConfig.TRAFFIC_MAX_COUNT), difficulty)))
	if _spawn_timer <= 0.0:
		_spawn_timer = lerpf(GameConfig.TRAFFIC_SPAWN_INTERVAL_START, GameConfig.TRAFFIC_SPAWN_INTERVAL_END, difficulty) * randf_range(0.75, 1.25)
		if target_count - active_count > 0:
			_try_spawn(front_z, difficulty, player.position.z)


func active_count() -> int:
	var count := 0
	for car in _pool:
		if car.active:
			count += 1
	return count


func lane_change_count() -> int:
	return _lane_change_count


func collision_count() -> int:
	return _collision_count


func _get_free_car() -> TrafficCar:
	for car in _pool:
		if not car.active:
			return car
	return null


func _random_traffic_speed(kind: String, difficulty: float) -> float:
	var spec := CarDatabase.get_spec(kind)
	if spec.has("traffic_min_speed"):
		return randf_range(float(spec["traffic_min_speed"]), float(spec["traffic_max_speed"]) * lerpf(0.9, 1.1, difficulty))
	var fast_chance := 0.16 + 0.22 * difficulty
	if randf() < fast_chance:
		return randf_range(lerpf(24.0, 28.0, difficulty), lerpf(30.0, GameConfig.TRAFFIC_SPEED_AT_MAX_DIFFICULTY, difficulty))
	return randf_range(GameConfig.TRAFFIC_MIN_SPEED + 1.0, GameConfig.TRAFFIC_MAX_SPEED * lerpf(0.85, 1.15, difficulty))


func _try_spawn(front_z: float, difficulty: float, player_z: float) -> void:
	var spawn_z := front_z + GameConfig.TRAFFIC_SPAWN_AHEAD
	if absf(spawn_z - player_z) < GameConfig.TRAFFIC_MIN_PLAYER_SPAWN_DISTANCE:
		return
	for attempt in 6:
		var lane := randi() % GameConfig.LANE_COUNT
		if not _is_lane_free(lane, spawn_z, GameConfig.TRAFFIC_SPAWN_GAP, null):
			continue
		var car := _get_free_car()
		if car == null:
			return
		car.activate(lane, spawn_z, _random_traffic_speed(car.kind, difficulty), CarVisuals.random_color_for(car.kind))
		return


func _is_lane_free(lane: int, z: float, gap: float, ignore_car: TrafficCar) -> bool:
	var lane_pos := GameConfig.lane_x(lane)
	for car in _pool:
		if not car.active or car == ignore_car:
			continue
		var same_place := car.lane == lane or car.target_lane == lane or absf(car.position.x - lane_pos) < 2.3
		if same_place and absf(car.position.z - z) < gap:
			return false
	return true


# --- Traffic AI -----------------------------------------------------------

func _update_ai(car: TrafficCar, delta: float, difficulty: float, player_pos: Vector2) -> void:
	# --- Car following: find the closest vehicle ahead in the same lane path ---
	var gap := 1e9
	var leader_speed := 0.0
	for other in _pool:
		if other == car or not other.active:
			continue
		if absf(other.position.x - car.target_x) < 2.65:
			var g := (car.position.z - other.position.z) - (car.half_length + other.half_length)
			if g > -1.5 and g < gap:
				gap = g
				leader_speed = other.speed
	var target_speed := car.desired_speed
	var want_brake := false
	if gap < 1e8:
		var safe_gap := 6.0 + car.speed * 1.15
		if gap < safe_gap:
			target_speed = minf(target_speed, maxf(0.0, leader_speed - 1.0) * clampf(gap / maxf(safe_gap, 1.0), 0.15, 0.95))
			want_brake = gap < safe_gap * 0.94
		elif gap < safe_gap + 12.0:
			target_speed = minf(target_speed, leader_speed + (gap - safe_gap) * 0.75)

	# --- React to the player: keep distance and leave room when overtaken ---
	var player_gap := 1e9
	if absf(player_pos.x - car.target_x) < 2.65:
		var pg := (car.position.z - player_pos.y) - (car.half_length + 2.0)
		if pg > -1.5:
			player_gap = pg
	if player_gap < 1e8:
		var p_safe := 8.0 + car.speed * 1.3
		if player_gap < p_safe:
			target_speed = minf(target_speed, maxf(0.0, car.speed - 2.5) * clampf(player_gap / maxf(p_safe, 1.0), 0.1, 0.9))
			want_brake = want_brake or player_gap < p_safe * 0.8
	# The player is right beside us: ease sideways inside the lane to leave room.
	var side_offset := 0.0
	if absf(car.position.z - player_pos.y) < 9.0 and absf(player_pos.x - car.position.x) < 2.4:
		side_offset = signf(car.position.x - player_pos.x) * 0.55
		if side_offset == 0.0:
			side_offset = 0.55
	car.target_speed = maxf(0.0, target_speed)
	car.brake_request = want_brake

	# --- Lane keeping: return to the lane centre (with the small avoid offset) ---
	car.lane_change_cooldown -= delta
	var base_x := GameConfig.lane_x(car.lane)
	var lim := GameConfig.ROAD_HALF_WIDTH - car.half_width - 0.3
	if absf(car.position.x - base_x) < 0.3:
		car.target_x = clampf(base_x + side_offset, -lim, lim)

	# --- Lane changes: overtake a slower car ahead, or change lane now and then ---
	if car.lane_change_cooldown > 0.0:
		return
	if absf(car.position.x - base_x) > 0.8:
		return
	var blocked := gap < 1e8 and gap < 14.0 + car.speed * 0.9 and leader_speed < car.desired_speed - 1.0
	var choice := -1
	if blocked:
		choice = _pick_overtake_lane(car, player_pos, true)
	elif randf() < 0.32 + 0.12 * difficulty:
		choice = _pick_overtake_lane(car, player_pos, false)
	if choice < 0:
		# Short retry when blocked so a car never stays stuck behind a slow leader.
		car.lane_change_cooldown = 0.7 if blocked else randf_range(2.0, 6.0)
		return
	car.lane = choice
	car.target_lane = choice
	car.target_x = GameConfig.lane_x(choice)
	car.lane_change_cooldown = randf_range(3.5, 8.0)
	_lane_change_count += 1


## Picks the best adjacent lane for a lane change, or -1 if both are blocked.
func _pick_overtake_lane(car: TrafficCar, player_pos: Vector2, overtake: bool) -> int:
	var best_lane := -1
	var best_score := -1e9
	for dir in [-1, 1]:
		var new_lane: int = car.lane + dir
		if new_lane < 0 or new_lane >= GameConfig.LANE_COUNT:
			continue
		var new_x := GameConfig.lane_x(new_lane)
		if not _lane_clear_for(new_x, new_lane, car, GameConfig.TRAFFIC_LANE_CHANGE_GAP + car.speed * 0.45, player_pos):
			continue
		var clear_ahead := 1e9
		var lead_speed := 0.0
		for other in _pool:
			if other == car or not other.active:
				continue
			if absf(other.position.x - new_x) < 2.7 or other.lane == new_lane or other.target_lane == new_lane:
				var g := (car.position.z - other.position.z) - (car.half_length + other.half_length)
				if g > -1.5 and g < clear_ahead:
					clear_ahead = g
					lead_speed = other.speed
		if absf(player_pos.x - new_x) < 2.8:
			var pg := (car.position.z - player_pos.y) - (car.half_length + 2.0)
			if pg > -1.5 and pg < clear_ahead:
				clear_ahead = pg
				lead_speed = 20.0
		var score := minf(clear_ahead, 60.0) + lead_speed * 0.5
		if overtake and lead_speed >= car.desired_speed:
			score -= 14.0
		if score > best_score:
			best_score = score
			best_lane = new_lane
	return best_lane


## True when no traffic car and not the player is close to the given lane spot.
func _lane_clear_for(new_x: float, new_lane: int, car: TrafficCar, required_gap: float, player_pos: Vector2) -> bool:
	for other in _pool:
		if other == car or not other.active:
			continue
		if absf(other.position.x - new_x) < 2.7 or other.lane == new_lane or other.target_lane == new_lane:
			if absf(other.position.z - car.position.z) < required_gap:
				return false
	# Never cut into the player.
	if absf(player_pos.x - new_x) < 3.0 and absf(player_pos.y - car.position.z) < 30.0:
		return false
	return true


# --- Collisions -----------------------------------------------------------

func _resolve_player_collisions(delta: float, player: PlayerCar, playing: bool) -> void:
	var p_prev := player.prev_pos
	var p_vel := player.velocity_2d()
	var p_yaw := player.yaw
	for car in _pool:
		if not car.active:
			continue
		# Broad phase.
		var c_cur := Vector2(car.position.x, car.position.z)
		var p_cur := Vector2(player.position.x, player.position.z)
		if absf(c_cur.y - p_cur.y) > car.half_length + player.half_length + 30.0 or absf(c_cur.x - p_cur.x) > car.half_width + player.half_width + 8.0:
			continue
		var c_prev := car.prev_pos
		var c_vel := car.velocity_2d()
		var hit := Collision.swept_boxes(p_prev, p_vel, p_yaw, player.half_width, player.half_length,
			c_prev, c_vel, car.yaw, car.half_width, car.half_length, delta)
		if not bool(hit["hit"]):
			continue
		var normal: Vector2 = hit["normal"]
		var point: Vector2 = hit["point"]
		var rel_v := c_vel - p_vel
		var closing := maxf(0.0, -rel_v.dot(normal))
		var inv_p := 1.0 / maxf(player.mass, 1.0)
		var inv_c := 1.0 / maxf(car.mass, 1.0)
		var solved := Collision.resolve_impulse(p_vel, c_vel, inv_p, inv_c, normal, 0.24, 0.35)
		var impulse: float = solved["impulse"]
		var new_p_vel: Vector2 = solved["a"]
		var new_c_vel: Vector2 = solved["b"]
		# Off-centre hits spin the cars.
		var p_r := point - p_prev
		var p_force := (new_p_vel - p_vel) * player.mass
		var p_torque := p_r.y * p_force.x - p_r.x * p_force.y
		var p_izz := player.mass * (player.half_width * player.half_width + player.half_length * player.half_length) / 3.0
		var c_r := point - c_prev
		var c_force := (new_c_vel - c_vel) * car.mass
		var c_torque := c_r.y * c_force.x - c_r.x * c_force.y
		var c_izz := car.mass * (car.half_width * car.half_width + car.half_length * car.half_length) / 3.0
		player.apply_collision_response(new_p_vel, p_torque / maxf(p_izz, 1.0) * 0.5)
		car.apply_collision_response(new_c_vel, c_torque / maxf(c_izz, 1.0) * 0.5)
		p_vel = new_p_vel
		_separate_pair(player, car)
		_collision_count += 1
		if playing and not _crash_reported:
			_crash_reported = true
			var strength := maxf(closing, absf(impulse) * inv_p + 2.0)
			player_crashed.emit(car, {
				"normal": normal,
				"point": Vector3(point.x, 0.65, point.y),
				"impact_speed": closing,
				"strength": strength,
			})
		# The impact slows the player's car a little extra (deformation / loss).
		if not playing:
			player.velocity *= 0.985


## Pushes two overlapping boxes apart along the minimum translation axis.
func _separate_pair(player: PlayerCar, car: TrafficCar) -> void:
	for iter in 3:
		var a := player.obb()
		var b := car.obb()
		var res := Collision.static_overlap(a["pos"], a["yaw"], a["hw"], a["hl"], b["pos"], b["yaw"], b["hw"], b["hl"])
		if not bool(res["hit"]):
			return
		var n: Vector2 = res["normal"]
		var depth: float = float(res["depth"]) + 0.02
		var inv_p := 1.0 / maxf(player.mass, 1.0)
		var inv_c := 1.0 / maxf(car.mass, 1.0)
		var total := inv_p + inv_c
		var push_c := depth * inv_c / total
		var push_p := depth * inv_p / total
		car.position.x += n.x * push_c
		car.position.z += n.y * push_c
		car.position.x = clampf(car.position.x, -(GameConfig.ROAD_HALF_WIDTH - car.half_width), GameConfig.ROAD_HALF_WIDTH - car.half_width)
		player.position.x = clampf(player.position.x - n.x * push_p, -GameConfig.PLAYER_MAX_X, GameConfig.PLAYER_MAX_X)
		player.position.z -= n.y * push_p


## Hard guarantee that traffic cars never overlap each other.
func _separate_traffic() -> void:
	var count := _pool.size()
	for i in count:
		var a := _pool[i]
		if not a.active:
			continue
		for j in range(i + 1, count):
			var b := _pool[j]
			if not b.active:
				continue
			if absf(a.position.z - b.position.z) > a.half_length + b.half_length + 1.0:
				continue
			if absf(a.position.x - b.position.x) > a.half_width + b.half_width + 0.6:
				continue
			var res := Collision.static_overlap(Vector2(a.position.x, a.position.z), a.yaw, a.half_width, a.half_length,
				Vector2(b.position.x, b.position.z), b.yaw, b.half_width, b.half_length)
			if not bool(res["hit"]):
				continue
			# The car further back (larger z) yields and slows to the front car's pace.
			var rear := a if a.position.z > b.position.z else b
			var front := b if rear == a else a
			var depth := float(res["depth"]) + 0.05
			rear.position.z += depth
			rear.position.x = move_toward(rear.position.x, rear.target_x, depth * 0.5)
			rear.speed = minf(rear.speed, front.speed)
			rear.target_speed = minf(rear.target_speed, front.speed)
			rear.prev_pos = Vector2(rear.position.x, rear.position.z)


func _report_overtakes(player_pos: Vector2, playing: bool) -> void:
	if not playing:
		return
	for car in _pool:
		if not car.active or car.passed:
			continue
		var dz := car.position.z - player_pos.y
		if dz > 0.0:
			car.passed = true
			var dx := absf(car.position.x - player_pos.x)
			var near_miss := dx < GameConfig.NEAR_MISS_GAP
			car_overtaken.emit(GameConfig.SCORE_NEAR_MISS if near_miss else GameConfig.SCORE_OVERTAKE, near_miss)
