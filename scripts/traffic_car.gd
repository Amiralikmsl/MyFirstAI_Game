class_name TrafficCar
extends Node3D
## One pooled traffic vehicle. It drives along -Z at its own desired speed,
## changes lanes smoothly, brakes for slower cars ahead and takes part in
## physical collisions with the player and with other traffic cars.

var active := false
var kind := "peugeot_206"
var lane := 0
var target_lane := 0
var speed := 0.0
var desired_speed := 15.0
var target_speed := 15.0
var brake_request := false
var accel := 1.8
var brake_decel := 6.0
var yaw := 0.0
var yaw_rate := 0.0
var lat_vel := 0.0
var half_width := 0.9
var half_length := 2.1
var height := 1.45
var mass := 1100.0
var passed := false
var lane_change_cooldown := 0.0

var prev_pos := Vector2.ZERO
var current_accel := 0.0
var target_x := 0.0

var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _wheel_radius := 0.3
var _front_axle_z := -1.2
var _rear_axle_z := 1.2
var _body_root: Node3D
var _body_meshes: Array = []
var _brake_lights: Array = []
var _lights_on := false
var _wheel_spin := 0.0
var _pitch := 0.0
var _roll := 0.0
var _lane_vel := 0.0


## Builds the vehicle model once, when the pool slot is created.
func setup(p_kind: String) -> void:
	kind = p_kind
	var spec := CarDatabase.get_spec(kind)
	var parts := CarVisuals.build_car(self, kind, Color.WHITE, false)
	_body_root = parts["body_root"]
	_wheels.assign(parts["wheels"])
	_front_wheels.assign(parts["front_wheels"])
	_body_meshes = parts["body_meshes"]
	_brake_lights = parts["brake_lights"]
	_wheel_radius = parts["wheel_radius"]
	_front_axle_z = parts["front_axle_z"]
	_rear_axle_z = parts["rear_axle_z"]
	half_width = parts["half_width"]
	half_length = parts["half_length"]
	height = parts["height"]
	mass = parts["mass"]
	# Traffic drives a little gentler than the player car.
	accel = maxf(1.0, float(spec["accel"]) * 0.8)
	brake_decel = maxf(4.0, float(spec["brake"]) * 0.72)
	visible = false


## Takes the car from the pool and places it on the road.
func activate(p_lane: int, z: float, p_speed: float, color: Color) -> void:
	lane = p_lane
	target_lane = p_lane
	target_x = GameConfig.lane_x(p_lane)
	speed = p_speed
	desired_speed = p_speed
	target_speed = p_speed
	brake_request = false
	accel = maxf(1.0, float(CarDatabase.get_spec(kind)["accel"]) * 0.8)
	brake_decel = maxf(4.0, float(CarDatabase.get_spec(kind)["brake"]) * 0.72)
	yaw = 0.0
	yaw_rate = 0.0
	lat_vel = 0.0
	position = Vector3(target_x, 0.0, z)
	prev_pos = Vector2(target_x, z)
	rotation = Vector3(0.0, 0.0, 0.0)
	current_accel = 0.0
	passed = false
	_wheel_spin = 0.0
	_pitch = 0.0
	_roll = 0.0
	lane_change_cooldown = randf_range(3.0, 9.0)
	active = true
	visible = true
	CarVisuals.repaint(_body_meshes, color)
	_set_brake_lights(false)
	if _body_root != null:
		_body_root.position = Vector3.ZERO
		_body_root.rotation = Vector3.ZERO


## Returns the car to the pool.
func deactivate() -> void:
	active = false
	visible = false
	brake_request = false
	_set_brake_lights(false)


func obb() -> Dictionary:
	return {
		"pos": Vector2(position.x, position.z),
		"yaw": yaw,
		"hw": half_width,
		"hl": half_length,
	}


func velocity_2d() -> Vector2:
	return Collision.forward_of(yaw) * speed + Vector2(lat_vel, 0.0)


## Applies the world velocity solved by a collision.
func apply_collision_response(new_velocity: Vector2, yaw_rate_delta: float) -> void:
	var fwd := Collision.forward_of(yaw)
	var new_speed := maxf(0.0, new_velocity.dot(fwd))
	lat_vel = new_velocity.x - fwd.x * new_speed
	speed = new_speed
	yaw_rate = clampf(yaw_rate + yaw_rate_delta, -1.8, 1.8)


func tick(delta: float) -> void:
	delta = maxf(delta, 0.0001)
	prev_pos = Vector2(position.x, position.z)

	# --- Longitudinal motion (smooth accelerate / brake) ---
	if speed < target_speed - 0.05:
		var a := accel
		speed = minf(speed + a * delta, target_speed)
		current_accel = a
	elif speed > target_speed + 0.05:
		var decel := minf(brake_decel, (speed - target_speed) / delta)
		speed = maxf(target_speed, speed - decel * delta)
		current_accel = -decel
	else:
		current_accel = move_toward(current_accel, 0.0, 4.0 * delta)

	# --- Lane change / sideways motion ---
	var lane_vel := clampf((target_x - position.x) * 2.4, -2.8, 2.8) + lat_vel
	_lane_vel = lane_vel
	lat_vel = move_toward(lat_vel, 0.0, 4.0 * delta)
	var yaw_target := -atan2(lane_vel, maxf(speed, 4.0)) * 0.55
	yaw = lerpf(yaw, yaw_target, 1.0 - exp(-7.0 * delta))
	yaw = wrapf(yaw + yaw_rate * delta, -0.6, 0.6)
	yaw_rate *= exp(-3.0 * delta)
	var fwd := Collision.forward_of(yaw)
	position.x += fwd.x * speed * delta + lane_vel * delta
	position.z += fwd.y * speed * delta
	position.x = clampf(position.x, -(GameConfig.ROAD_HALF_WIDTH - half_width), GameConfig.ROAD_HALF_WIDTH - half_width)
	rotation = Vector3(0.0, yaw, 0.0)

	_update_visuals(delta)


func _update_visuals(delta: float) -> void:
	# Body roll / pitch from lateral and longitudinal acceleration.
	var roll_target := clampf(-_lane_vel * 0.012, -0.05, 0.05)
	var pitch_target := clampf(current_accel * 0.005, -0.04, 0.03)
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-6.0 * delta))
	_pitch = lerpf(_pitch, pitch_target, 1.0 - exp(-6.0 * delta))
	if _body_root != null:
		_body_root.rotation = Vector3(_pitch, 0.0, _roll)
	_wheel_spin = fmod(_wheel_spin - speed * delta / maxf(_wheel_radius, 0.05), TAU)
	for pivot in _wheels:
		pivot.rotation.x = _wheel_spin
	for pivot in _front_wheels:
		pivot.rotation.y = -yaw * 0.8
	_set_brake_lights(brake_request or current_accel < -1.2)


func _set_brake_lights(on: bool) -> void:
	if on == _lights_on and not _brake_lights.is_empty():
		return
	_lights_on = on
	if not _brake_lights.is_empty():
		CarVisuals.set_brake_lights(_brake_lights, on)
