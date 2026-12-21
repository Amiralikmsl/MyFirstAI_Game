class_name PlayerCar
extends Node3D
## The player's car. Moves along -Z with smooth acceleration, braking and
## lateral steering. Steering and throttle come from touch buttons and keys.

var speed := 0.0
var max_speed := GameConfig.PLAYER_BASE_MAX_SPEED
var lateral_speed := 0.0
var controls_enabled := false
var crashed := false

# Touch state, written by the HUD every frame.
var touch_steer := 0.0
var touch_gas := false
var touch_brake := false

var half_width := GameConfig.PLAYER_HALF_WIDTH
var half_length := GameConfig.PLAYER_HALF_LENGTH

var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _wheel_radius := 0.34
var _yaw := 0.0
var _roll := 0.0


func _ready() -> void:
	var parts := CarVisuals.build_car(self, CarVisuals.Style.SEDAN, CarVisuals.PLAYER_COLOR, true)
	_wheels.assign(parts["wheels"])
	_front_wheels.assign(parts["front_wheels"])
	_wheel_radius = parts["wheel_radius"]


## Puts the car back at the start. `start_speed` is in m/s.
func reset(start_speed: float, x: float) -> void:
	speed = start_speed
	lateral_speed = 0.0
	crashed = false
	controls_enabled = false
	touch_steer = 0.0
	touch_gas = false
	touch_brake = false
	_yaw = 0.0
	_roll = 0.0
	position = Vector3(x, 0.0, 0.0)
	rotation = Vector3.ZERO


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var steer := 0.0
	var gas := false
	var brake := false
	if controls_enabled and not crashed:
		steer = touch_steer
		if Input.is_action_pressed("steer_left"):
			steer -= 1.0
		if Input.is_action_pressed("steer_right"):
			steer += 1.0
		steer = clampf(steer, -1.0, 1.0)
		gas = touch_gas or Input.is_action_pressed("accelerate")
		brake = touch_brake or Input.is_action_pressed("brake")
	_update_speed(delta, gas, brake)
	_update_movement(delta, steer)
	_update_visuals(delta)


func _update_speed(delta: float, gas: bool, brake: bool) -> void:
	if crashed:
		speed = move_toward(speed, 0.0, GameConfig.PLAYER_CRASH_DECEL * delta)
	elif brake:
		speed = move_toward(speed, 0.0, GameConfig.PLAYER_BRAKE_DECEL * delta)
	elif gas:
		# Acceleration fades a little near the top speed for a smooth pull.
		var ratio := clampf(speed / max_speed, 0.0, 1.0)
		var accel := GameConfig.PLAYER_ACCEL * (1.0 - 0.6 * ratio)
		speed = minf(speed + accel * delta, max_speed)
	else:
		speed = move_toward(speed, 0.0, GameConfig.PLAYER_COAST_DECEL * delta)


func _update_movement(delta: float, steer: float) -> void:
	# The car can only move sideways while it is rolling forward.
	var speed_factor := clampf(speed / 15.0, 0.35, 1.0)
	var target_lat := 0.0
	if not crashed and speed > 1.0:
		target_lat = steer * GameConfig.PLAYER_MAX_LATERAL_SPEED * speed_factor
	lateral_speed = move_toward(lateral_speed, target_lat, GameConfig.PLAYER_LATERAL_ACCEL * delta)
	position.z -= speed * delta
	var next_x := position.x + lateral_speed * delta
	if next_x > GameConfig.PLAYER_MAX_X:
		next_x = GameConfig.PLAYER_MAX_X
		lateral_speed = 0.0
	elif next_x < -GameConfig.PLAYER_MAX_X:
		next_x = -GameConfig.PLAYER_MAX_X
		lateral_speed = 0.0
	position.x = next_x


func _update_visuals(delta: float) -> void:
	var flat_max := maxf(GameConfig.PLAYER_MAX_LATERAL_SPEED * 0.7, 0.01)
	var lat_ratio := clampf(lateral_speed / flat_max, -1.0, 1.0)
	var yaw_target := -lat_ratio * GameConfig.PLAYER_MAX_YAW
	var roll_target := -lat_ratio * GameConfig.PLAYER_MAX_ROLL
	_yaw = lerpf(_yaw, yaw_target, 1.0 - exp(-10.0 * delta))
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-8.0 * delta))
	rotation = Vector3(0.0, _yaw, _roll)
	var spin := speed * delta / _wheel_radius
	for pivot in _wheels:
		pivot.rotation.x = fmod(pivot.rotation.x - spin, TAU)
	var steer_angle := -lat_ratio * 0.35
	for pivot in _front_wheels:
		pivot.rotation.y = steer_angle
