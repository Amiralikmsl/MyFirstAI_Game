class_name PlayerCar
extends Node3D
## The player's car with a bicycle-model driving simulation.
##
## - Progressive, speed-sensitive steering with natural return to centre.
## - Tire grip, slip angles, understeer / oversteer and lateral scrub.
## - Engine torque curve, automatic gearbox, RPM, engine braking, drag.
## - Grip-limited braking with weight transfer to the front axle.
## - Suspension visuals: body roll, dive / squat, heave and wheel travel.
## - World-space velocity so collisions exchange real momentum.

const IDLE_RPM := 900.0
const REDLINE_RPM := 6400.0
const SHIFT_UP_RPM := 5650.0
const SHIFT_DOWN_RPM := 1750.0
const GEAR_RATIOS: Array[float] = [3.30, 2.00, 1.38, 1.00, 0.78]
const FINAL_DRIVE := 3.90
const GRAVITY := 9.81

# --- Public state (read by the game controller, camera and tests) --------
var car_id := CarDatabase.STARTING_CAR
var color := Color(0.86, 0.1, 0.09)
var speed := 0.0                  # forward speed along the car heading (m/s)
var max_speed := 56.0             # current allowed top speed (m/s)
var lateral_speed := 0.0          # sideways speed in the car frame (m/s)
var controls_enabled := false
var crashed := false
var steering_sensitivity := 1.0
var touch_steer := 0.0
var touch_gas := false
var touch_brake := false
var touch_handbrake := false
var headlights_on := true

# Physical state
var velocity := Vector2.ZERO      # world velocity (x, z) in m/s
var yaw := 0.0
var yaw_rate := 0.0
var steer_angle := 0.0            # front wheel angle in radians, + = right
var steer_input := 0.0            # smoothed steering input -1..1
var throttle := 0.0
var brake_input := 0.0
var rpm := IDLE_RPM
var gear := 1
var shift_timer := 0.0
var acceleration_long := 0.0
var lateral_accel := 0.0
var slip_amount := 0.0            # 0..1 tire slip (for sound and smoke)
var half_width := 0.9
var half_length := 2.1
var height := 1.44
var mass := 1050.0
var wheelbase := 2.44

# Car performance, set from CarDatabase.effective_stats().
var accel_power := 3.0
var brake_force := 9.0
var grip := 9.2
var steer_speed := 3.3

# Frame history for continuous collision detection.
var prev_pos := Vector2.ZERO

# --- Model and suspension state ------------------------------------------
var _model: Node3D
var _body_root: Node3D
var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _brake_lights: Array = []
var _wheel_radius := 0.3
var _front_axle_z := -1.2
var _rear_axle_z := 1.2
var _pitch := 0.0
var _roll := 0.0
var _heave := 0.0
var _heave_vel := 0.0
var _brake_lights_on := false
var _handbrake := false
var _headlights: Array[SpotLight3D] = []
var _smoke: CPUParticles3D
var _wheel_spin := 0.0


func _ready() -> void:
	process_priority = -20
	_build_smoke()
	set_car(car_id, color)


# --- Setup ----------------------------------------------------------------

## Rebuilds the 3D model for the selected car and paint colour.
func set_car(id: String, paint_color: Color) -> void:
	car_id = id
	color = paint_color
	if _model != null and is_instance_valid(_model):
		remove_child(_model)
		_model.queue_free()
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	var parts := CarVisuals.build_car(_model, id, paint_color, true)
	_body_root = parts["body_root"]
	_wheels.assign(parts["wheels"])
	_front_wheels.assign(parts["front_wheels"])
	_brake_lights = parts["brake_lights"]
	_wheel_radius = parts["wheel_radius"]
	_front_axle_z = parts["front_axle_z"]
	_rear_axle_z = parts["rear_axle_z"]
	half_width = parts["half_width"]
	half_length = parts["half_length"]
	height = parts["height"]
	mass = parts["mass"]
	wheelbase = parts["wheelbase"]
	_brake_lights_on = false
	# Working headlights for the player car (no shadows, mobile friendly).
	_headlights.clear()
	for sx in [-0.52, 0.52]:
		var light := SpotLight3D.new()
		light.position = Vector3(sx * half_width * 1.4, 0.68, -half_length + 0.05)
		light.rotation = Vector3(deg_to_rad(-3.0), 0.0, 0.0)
		light.light_color = Color(1.0, 0.96, 0.86)
		light.light_energy = 2.2
		light.spot_range = 26.0
		light.spot_angle = 28.0
		light.spot_attenuation = 1.2
		light.shadow_enabled = false
		_body_root.add_child(light)
		_headlights.append(light)
	_apply_headlights()


## Turns the working headlights (spot lights) on or off from the HUD switch.
func set_headlights(on: bool) -> void:
	if on == headlights_on:
		return
	headlights_on = on
	_apply_headlights()


func _apply_headlights() -> void:
	for light in _headlights:
		if is_instance_valid(light):
			light.visible = headlights_on


func _build_smoke() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.name = "TireSmoke"
	_smoke.amount = 18
	_smoke.lifetime = 0.65
	_smoke.local_coords = false
	_smoke.emitting = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	quad.material = CarVisuals._smoke_material()
	_smoke.mesh = quad
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.55
	_smoke.direction = Vector3(0, 1, 0.4)
	_smoke.spread = 28.0
	_smoke.gravity = Vector3(0, 0.35, 0.2)
	_smoke.initial_velocity_min = 0.4
	_smoke.initial_velocity_max = 1.6
	_smoke.scale_amount_min = 0.6
	_smoke.scale_amount_max = 1.4
	_smoke.color = Color(0.85, 0.85, 0.87, 0.42)
	_smoke.position = Vector3(0, 0.14, _rear_axle_z)
	add_child(_smoke)


## Applies performance data from the garage upgrades and car database.
func apply_stats(stats: Dictionary) -> void:
	if stats.has("id"):
		car_id = str(stats["id"])
	accel_power = float(stats.get("accel", 3.0))
	brake_force = float(stats.get("brake", 9.0))
	grip = float(stats.get("grip", 9.2))
	steer_speed = float(stats.get("steer", 3.3))
	var vmax := float(stats.get("vmax", 56.0))
	max_speed = vmax


## Puts the car back at the start. `start_speed` is in m/s.
func reset(start_speed: float, x: float) -> void:
	speed = start_speed
	velocity = Vector2(0.0, -start_speed)
	yaw = 0.0
	yaw_rate = 0.0
	steer_angle = 0.0
	steer_input = 0.0
	throttle = 0.0
	brake_input = 0.0
	lateral_speed = 0.0
	rpm = IDLE_RPM
	gear = 1
	shift_timer = 0.0
	acceleration_long = 0.0
	lateral_accel = 0.0
	slip_amount = 0.0
	crashed = false
	controls_enabled = false
	touch_steer = 0.0
	touch_gas = false
	touch_brake = false
	touch_handbrake = false
	_handbrake = false
	_pitch = 0.0
	_roll = 0.0
	_heave = 0.0
	_heave_vel = 0.0
	_wheel_spin = 0.0
	position = Vector3(x, 0.0, 0.0)
	rotation = Vector3(0.0, 0.0, 0.0)
	prev_pos = Vector2(x, 0.0)
	if _body_root != null:
		_body_root.position = Vector3.ZERO
		_body_root.rotation = Vector3.ZERO
	if _smoke != null:
		_smoke.emitting = false
	_set_brake_lights(false)


# --- Collision interface --------------------------------------------------

func obb() -> Dictionary:
	return {
		"pos": Vector2(position.x, position.z),
		"yaw": yaw,
		"hw": half_width,
		"hl": half_length,
	}


func velocity_2d() -> Vector2:
	return velocity


## Applies the world velocity and yaw-rate change solved by a collision.
func apply_collision_response(new_velocity: Vector2, yaw_rate_delta: float) -> void:
	velocity = new_velocity
	yaw_rate = clampf(yaw_rate + yaw_rate_delta, -2.5, 2.5)


# --- Main loop ------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	prev_pos = Vector2(position.x, position.z)
	var steer_in := 0.0
	var gas := false
	var brake := false
	var handbrake := false
	if controls_enabled and not crashed:
		steer_in = touch_steer
		if Input.is_action_pressed("steer_left"):
			steer_in -= 1.0
		if Input.is_action_pressed("steer_right"):
			steer_in += 1.0
		steer_in = clampf(steer_in, -1.0, 1.0)
		gas = touch_gas or Input.is_action_pressed("accelerate")
		brake = touch_brake or Input.is_action_pressed("brake")
		handbrake = touch_handbrake
	_handbrake = handbrake
	_update_inputs(delta, steer_in, gas, brake)
	if crashed:
		_simulate_crash(delta)
	else:
		var steps := 2
		var h := delta / float(steps)
		for i in steps:
			_physics_step(h)
		rotation.y = yaw
	_update_visuals(delta)


func _update_inputs(delta: float, steer_in: float, gas: bool, brake: bool) -> void:
	var target := clampf(steer_in * steering_sensitivity, -1.0, 1.0) if not crashed else 0.0
	var pressing := absf(target) > absf(steer_input) and (target * steer_input >= 0.0 or absf(steer_input) < 0.05)
	var rate := (2.4 + 0.9 * steering_sensitivity) if pressing else 5.2
	steer_input = move_toward(steer_input, target, rate * delta)
	throttle = move_toward(throttle, 1.0 if (gas and not crashed) else 0.0, 4.5 * delta)
	brake_input = move_toward(brake_input, 1.0 if (brake and not crashed) else 0.0, 7.0 * delta)


# --- Driving physics ------------------------------------------------------

func _physics_step(h: float) -> void:
	var fwd := Collision.forward_of(yaw)
	var right := Collision.right_of(yaw)
	var u := maxf(velocity.dot(fwd), 0.0)
	var w := velocity.dot(right)

	# Progressive, speed-sensitive steering angle.
	var speed_ratio := clampf(u / maxf(max_speed, 1.0), 0.0, 1.0)
	var max_steer := lerpf(0.48, 0.032, pow(speed_ratio, 0.55)) * (0.85 + 0.15 * minf(steer_speed / 3.0, 1.3))
	var steer_rate := lerpf(3.6, 2.3, speed_ratio) * (0.75 + 0.25 * steer_speed)
	steer_angle = move_toward(steer_angle, steer_input * max_steer, steer_rate * h)

	_update_gearbox(h, u)

	# --- Longitudinal forces ---
	var accel_long := 0.0
	if throttle > 0.01:
		var x := clampf((rpm - 800.0) / (REDLINE_RPM - 800.0), 0.0, 1.0)
		var torque := 0.82 + 0.30 * sin(PI * pow(x, 0.85))
		var taper := clampf(1.0 - 0.60 * pow(u / maxf(max_speed, 1.0), 3.0), 0.0, 1.0)
		var drive := accel_power * throttle * torque * taper
		if shift_timer > 0.0:
			drive *= 0.05
		accel_long += minf(drive, grip * 0.98)
	# Aerodynamic drag and rolling resistance.
	accel_long -= 0.00040 * u * u
	if u > 0.1:
		accel_long -= 0.22
	# Engine braking while coasting.
	if throttle < 0.05 and brake_input < 0.05:
		accel_long -= 0.85 + 0.022 * u
	# Grip-limited braking.
	if brake_input > 0.01 and u > 0.0:
		var brake_cap := minf(brake_force, grip * 0.98)
		accel_long -= brake_cap * brake_input
	# Handbrake: locks the rear wheels, strong deceleration and a rear slide.
	if _handbrake and u > 0.05:
		accel_long -= minf(brake_force * 0.95, grip * 1.15)

	# --- Lateral tire model (bicycle model with slip angles) ---
	var a_dist := wheelbase * 0.42      # CG to front axle
	var b_dist := wheelbase - a_dist    # CG to rear axle
	var u_safe := maxf(u, 1.2)
	var w_f := w - a_dist * yaw_rate
	var w_r := w + b_dist * yaw_rate
	var delta := steer_angle
	var alpha_f := atan2(w_f, u_safe) - delta
	var alpha_r := atan2(w_r, u_safe)
	var cos_d := cos(delta)

	# Longitudinal weight transfer: braking loads the front, throttle loads the rear.
	var load_shift := clampf(mass * acceleration_long * 0.48 / maxf(wheelbase, 1.0), -mass * GRAVITY * 0.12, mass * GRAVITY * 0.12)
	var fz_f := maxf(mass * GRAVITY * 0.58 - load_shift, mass * GRAVITY * 0.18)
	var fz_r := maxf(mass * GRAVITY * 0.42 + load_shift, mass * GRAVITY * 0.18)
	# `grip` is the peak lateral acceleration in m/s^2, so the tire friction
	# coefficient is grip / g and Fmax = mu * Fz = grip * mass * load_share.
	var mu := grip / GRAVITY
	var fmax_f := mu * fz_f
	var fmax_r := mu * fz_r
	if _handbrake:
		fmax_r *= 0.55
	var peak_alpha := 0.12
	var fyf := -fmax_f * tanh(alpha_f / peak_alpha) * _grip_fade(alpha_f, 0.55)
	var fyr := -fmax_r * tanh(alpha_r / peak_alpha) * _grip_fade(alpha_r, 0.42)
	var f_lat := fyf * cos_d + fyr
	var lat_accel := f_lat / mass

	# Yaw moment from front and rear lateral forces.
	var yaw_moment := -a_dist * fyf * cos_d + b_dist * fyr
	var width := half_width * 2.0
	var izz := mass * (wheelbase * wheelbase + width * width) / 12.0 * 1.6
	yaw_rate += (yaw_moment / izz) * h
	# Electronic stability assist (mobile-friendly): yaw rate may not exceed
	# what the steering asks for or what tire grip allows, so the rear never
	# snaps into an uncontrolled spin. With the wheel released the car also
	# straightens back toward the road direction.
	var align := 0.0
	if absf(steer_input) < 0.08 and absf(steer_angle) < 0.06:
		# Self-aligning: with the wheel released, turn back toward the road axis.
		align = -yaw * 2.4
	var yaw_target := clampf(-u * steer_angle / maxf(wheelbase, 1.0) * 0.85 + align, -1.5, 1.5)
	var grip_yaw := grip / maxf(u, 8.0) * 0.95
	yaw_target = clampf(yaw_target, -grip_yaw, grip_yaw)
	if absf(yaw_rate - yaw_target) > 0.04:
		yaw_rate = move_toward(yaw_rate, yaw_target, 6.0 * h)
	yaw_rate = clampf(yaw_rate, -1.5, 1.5)
	# Tire scrub slows the car when sliding sideways.
	var slip_f := clampf((absf(alpha_f) - 0.11) / 0.30, 0.0, 1.0)
	var slip_r := clampf((absf(alpha_r) - 0.11) / 0.30, 0.0, 1.0)
	var slip := maxf(slip_f, slip_r)
	if brake_input > 0.75 and u > 6.0:
		slip = maxf(slip, clampf(brake_input * 0.45, 0.0, 0.6))
	if _handbrake and u > 2.0:
		slip = maxf(slip, clampf(0.32 + u * 0.012, 0.0, 0.62))
	slip_amount = clampf(slip, 0.0, 1.0)

	# Body-frame accelerations (include centripetal coupling terms).
	var u_dot := accel_long - w * yaw_rate - absf(w) * 0.16
	var w_dot := lat_accel + u * yaw_rate
	u += u_dot * h
	w += w_dot * h
	u = clampf(u, 0.0, max_speed)
	# Cap body slip so aggressive turns stay controlled (no excessive sliding).
	var max_body_slip := maxf(0.14 * u, 0.6)
	w = clampf(w, -max_body_slip, max_body_slip)
	# Lateral velocity dies out quickly when the car is slow (no sliding in place).
	if u < 1.5:
		w *= exp(-6.0 * h)
	yaw += yaw_rate * h
	yaw = wrapf(yaw, -PI, PI)

	# Rebuild world velocity and integrate position.
	fwd = Collision.forward_of(yaw)
	right = Collision.right_of(yaw)
	velocity = fwd * u + right * w
	var next_pos := Vector2(position.x, position.z) + velocity * h
	next_pos = _clamp_to_road(next_pos)

	position = Vector3(next_pos.x, 0.0, next_pos.y)
	speed = u
	lateral_speed = w
	var blend := 1.0 - exp(-9.0 * h)
	acceleration_long = lerpf(acceleration_long, u_dot + (w * yaw_rate), blend)
	lateral_accel = lerpf(lateral_accel, lat_accel, blend)


func _grip_fade(alpha: float, fade: float) -> float:
	var a := absf(alpha)
	if a <= 0.22:
		return 1.0
	return clampf(1.0 - fade * clampf((a - 0.22) / 0.35, 0.0, 1.0), 0.4, 1.0)


func _clamp_to_road(next_pos: Vector2) -> Vector2:
	var lim := GameConfig.PLAYER_MAX_X
	if absf(next_pos.x) > lim:
		var side := signf(next_pos.x)
		next_pos.x = side * lim
		# Hit the barrier: remove outward velocity and scrub speed.
		var fwd := Collision.forward_of(yaw)
		var right := Collision.right_of(yaw)
		var u := maxf(velocity.dot(fwd), 0.0)
		var w := velocity.dot(right)
		if w * side > 0.0:
			w = 0.0
			u *= maxf(0.0, 1.0 - 0.8 * 0.016)
			yaw_rate *= 0.4
		velocity = fwd * u + right * w
		# Ease yaw back toward the road direction (the barrier straightens the car).
		yaw = move_toward(yaw, 0.0, 0.35 * 0.016)
		rotation.y = yaw
	return next_pos


func _update_gearbox(h: float, u: float) -> void:
	var wheel_rpm := u / maxf(_wheel_radius, 0.05) * 60.0 / TAU
	var ratio := GEAR_RATIOS[gear - 1] * FINAL_DRIVE
	if shift_timer > 0.0:
		shift_timer -= h
	else:
		rpm = clampf(wheel_rpm * ratio, IDLE_RPM, REDLINE_RPM)
		if rpm > SHIFT_UP_RPM and gear < GEAR_RATIOS.size():
			gear += 1
			shift_timer = 0.26
		elif rpm < SHIFT_DOWN_RPM and gear > 1:
			gear -= 1
			shift_timer = 0.16
	ratio = GEAR_RATIOS[gear - 1] * FINAL_DRIVE
	rpm = clampf(wheel_rpm * ratio, IDLE_RPM, REDLINE_RPM)
	if u < 3.0 and throttle > 0.05:
		rpm = maxf(rpm, lerpf(1100.0, 2400.0, throttle))


func _simulate_crash(delta: float) -> void:
	yaw_rate *= exp(-3.5 * delta)
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)
	rotation.y = yaw
	var speed_mag := velocity.length()
	speed_mag = maxf(0.0, speed_mag - GameConfig.PLAYER_CRASH_DECEL * delta)
	if speed_mag > 0.001:
		velocity = velocity.normalized() * speed_mag
	else:
		velocity = Vector2.ZERO
	var next_pos := Vector2(position.x, position.z) + velocity * delta
	next_pos.x = clampf(next_pos.x, -GameConfig.PLAYER_MAX_X, GameConfig.PLAYER_MAX_X)
	position = Vector3(next_pos.x, 0.0, next_pos.y)
	speed = maxf(0.0, velocity.dot(Collision.forward_of(yaw)))
	lateral_speed = velocity.dot(Collision.right_of(yaw))
	slip_amount = clampf(speed_mag / 25.0, 0.0, 1.0)
	acceleration_long = lerpf(acceleration_long, -12.0, 1.0 - exp(-6.0 * delta))
	lateral_accel = lerpf(lateral_accel, 0.0, 1.0 - exp(-6.0 * delta))


# --- Visuals: suspension, wheels, lights, smoke ---------------------------

func _road_bump(z: float) -> float:
	var b := sin(z * 0.55) * 0.0045 + sin(z * 1.37 + 1.3) * 0.0025
	# Small thump at each 40 m segment joint.
	var joint := absf(fposmod(z + 20.0, 40.0) - 20.0)
	b += 0.010 * exp(-(joint * joint) / 2.0)
	return b


func _update_visuals(delta: float) -> void:
	# Body roll and pitch from smoothed accelerations.
	var pitch_target := clampf(acceleration_long * 0.0050, -0.055, 0.038)
	var roll_target := clampf(lateral_accel * 0.0068, -0.075, 0.075)
	if crashed:
		pitch_target = clampf(pitch_target, -0.04, 0.0)
		roll_target *= 0.5
	_pitch = lerpf(_pitch, pitch_target, 1.0 - exp(-7.0 * delta))
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-6.0 * delta))
	if _body_root != null:
		# Spring-damper heave over road bumps (kept tiny to avoid shaking).
		var target_h := _road_bump(position.z)
		_heave_vel += (target_h - _heave) * 110.0 * delta - _heave_vel * 14.0 * delta
		_heave += _heave_vel * delta
		_heave = clampf(_heave, -0.028, 0.028)
		_body_root.position = Vector3(0.0, _heave, 0.0)
		_body_root.rotation = Vector3(_pitch, 0.0, _roll)

	# Wheels: spin, steering angle, and small suspension travel.
	if not crashed:
		_wheel_spin = fmod(_wheel_spin - speed * delta / maxf(_wheel_radius, 0.05), TAU)
	else:
		_wheel_spin = fmod(_wheel_spin - speed * delta * 0.2 / maxf(_wheel_radius, 0.05), TAU)
	var front_y := _wheel_radius + clampf(_road_bump(position.z + _front_axle_z), -0.025, 0.025)
	var rear_y := _wheel_radius + clampf(_road_bump(position.z + _rear_axle_z), -0.025, 0.025)
	for pivot in _wheels:
		pivot.rotation.x = _wheel_spin
		var local_z := pivot.position.z
		pivot.position.y = front_y if local_z < 0.0 else rear_y
	var steer_visual := -steer_angle
	for pivot in _front_wheels:
		pivot.rotation.y = steer_visual

	# Brake lights.
	var lights_on := brake_input > 0.08 or crashed or _handbrake
	_set_brake_lights(lights_on)

	# Tire smoke on hard braking or aggressive sliding.
	if _smoke != null:
		var should_smoke := (not crashed) and (slip_amount > 0.30 or (brake_input > 0.7 and speed > 8.0))
		_smoke.emitting = should_smoke
		_smoke.position = Vector3(0.0, 0.14, _rear_axle_z)


func _set_brake_lights(on: bool) -> void:
	if on == _brake_lights_on and not _brake_lights.is_empty():
		return
	_brake_lights_on = on
	if not _brake_lights.is_empty():
		CarVisuals.set_brake_lights(_brake_lights, on)


## Current speed in km/h for the HUD speedometer.
func speed_kmh() -> float:
	return speed * 3.6


func rpm_ratio() -> float:
	return clampf((rpm - IDLE_RPM) / (REDLINE_RPM - IDLE_RPM), 0.0, 1.0)
