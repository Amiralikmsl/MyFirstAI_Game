class_name ChaseCamera
extends Camera3D
## Third-person Traffic Racer style camera.
## It sits behind and above the car, looks down toward the road, shows the
## rear of the car near the bottom-centre of the screen and keeps a large
## part of the highway ahead in view. Acceleration, braking and collisions
## add small, smooth camera moves (never heavy shaking).

@export var target_path: NodePath
@export var height := 4.4
@export var distance := 9.0
@export var look_ahead := 20.0
@export var look_height := 1.05
@export var base_fov := 62.0
@export var max_fov := 74.0
@export var fov_reference_speed := 60.0
## How much of the car's sideways motion the camera copies (0 = none, 1 = all).
@export var x_follow := 0.92
@export var look_x_follow := 0.80
@export var follow_smoothing := 9.0
## Extra distance behind the car while accelerating (metres at full throttle).
@export var accel_pull := 0.55
## Extra distance reduction while braking (metres at full braking).
@export var brake_push := 0.35

## Camera views cycled by the HUD camera switch button.
const VIEWS: Array[Dictionary] = [
	{"name": "CHASE", "height": 4.4, "distance": 9.0, "look_ahead": 20.0, "look_height": 1.05, "base_fov": 62.0, "max_fov": 74.0, "x_follow": 0.92, "look_x": 0.80},
	{"name": "FAR CHASE", "height": 5.6, "distance": 12.5, "look_ahead": 24.0, "look_height": 1.25, "base_fov": 58.0, "max_fov": 70.0, "x_follow": 0.94, "look_x": 0.86},
	{"name": "BUMPER", "height": 0.92, "distance": -2.55, "look_ahead": 26.0, "look_height": 1.05, "base_fov": 70.0, "max_fov": 86.0, "x_follow": 1.0, "look_x": 1.0},
]

var view_index := 0

var _target: PlayerCar
var _cam_x := 0.0
var _cam_y := 4.4
var _shake := 0.0
var _shake_time := 0.0
var _roll := 0.0
# Smoothed view parameters (eased toward the selected view).
var _cur_height := 4.4
var _cur_distance := 9.0
var _cur_look_ahead := 20.0
var _cur_look_height := 1.05
var _cur_base_fov := 62.0
var _cur_max_fov := 74.0
var _cur_x_follow := 0.92
var _cur_look_x := 0.80
# Smoothed throttle / brake camera offset and tilt.
var _dolly := 0.0
var _tilt := 0.0


func _ready() -> void:
	process_priority = 20
	if target_path != NodePath():
		_target = get_node(target_path) as PlayerCar
	_snap_view()
	if _target != null:
		_cam_x = _target.position.x * _cur_x_follow
		_cam_y = _cur_height


## Switches to the next camera view (chase, far chase, bumper).
func next_view() -> void:
	view_index = (view_index + 1) % VIEWS.size()


func view_name() -> String:
	return str(VIEWS[view_index]["name"])


func _snap_view() -> void:
	var v: Dictionary = VIEWS[view_index]
	_cur_height = float(v["height"])
	_cur_distance = float(v["distance"])
	_cur_look_ahead = float(v["look_ahead"])
	_cur_look_height = float(v["look_height"])
	_cur_base_fov = float(v["base_fov"])
	_cur_max_fov = float(v["max_fov"])
	_cur_x_follow = float(v["x_follow"])
	_cur_look_x = float(v["look_x"])


## Adds a short camera shake (used on crashes).
func shake(amount: float) -> void:
	_shake = maxf(_shake, minf(amount, 1.0))


## Snaps the camera behind the car (used when a run starts).
func reset_view() -> void:
	if _target == null:
		return
	_snap_view()
	_cam_x = _target.position.x * _cur_x_follow
	_cam_y = _cur_height
	_shake = 0.0
	_roll = 0.0
	_dolly = 0.0
	_tilt = 0.0
	fov = _cur_base_fov


func _process(delta: float) -> void:
	if _target == null:
		return
	delta = minf(delta, 0.05)
	var v: Dictionary = VIEWS[view_index]
	var vk := 1.0 - exp(-5.0 * delta)
	_cur_height = lerpf(_cur_height, float(v["height"]), vk)
	_cur_distance = lerpf(_cur_distance, float(v["distance"]), vk)
	_cur_look_ahead = lerpf(_cur_look_ahead, float(v["look_ahead"]), vk)
	_cur_look_height = lerpf(_cur_look_height, float(v["look_height"]), vk)
	_cur_base_fov = lerpf(_cur_base_fov, float(v["base_fov"]), vk)
	_cur_max_fov = lerpf(_cur_max_fov, float(v["max_fov"]), vk)
	_cur_x_follow = lerpf(_cur_x_follow, float(v["x_follow"]), vk)
	_cur_look_x = lerpf(_cur_look_x, float(v["look_x"]), vk)
	var tp := _target.position
	var k := 1.0 - exp(-follow_smoothing * delta)
	_cam_x = lerpf(_cam_x, tp.x * _cur_x_follow, k)
	_cam_y = lerpf(_cam_y, _cur_height, k)

	# --- Subtle throttle / brake camera move --------------------------------
	# Accelerating: the camera falls back a little and tilts up slightly.
	# Braking: the camera moves a little closer and tilts down slightly.
	var bumper_view := view_index == 2
	var accel_n := clampf(_target.acceleration_long / 9.0, -1.0, 1.0)
	var dolly_target := 0.0
	if not bumper_view:
		dolly_target = accel_pull * maxf(accel_n, 0.0) - brake_push * maxf(-accel_n, 0.0)
	_dolly = lerpf(_dolly, dolly_target, 1.0 - exp(-4.5 * delta))
	_tilt = lerpf(_tilt, accel_n * 0.012 if not bumper_view else 0.0, 1.0 - exp(-4.0 * delta))

	# Forward motion is copied exactly so the car keeps its place on screen.
	_shake = move_toward(_shake, 0.0, delta * 1.9)
	_shake_time += delta * 42.0
	var shake_offset := Vector3.ZERO
	if _shake > 0.0:
		shake_offset = Vector3(sin(_shake_time * 1.3) * 0.22, sin(_shake_time * 1.9 + 1.0) * 0.18, 0.0) * _shake
	var cam_h := _cam_y + _tilt * _cur_distance * 0.6
	global_position = Vector3(_cam_x, cam_h, tp.z + _cur_distance + _dolly) + shake_offset
	var look_x := tp.x * _cur_look_x + _target.steer_input * 0.7
	var look_y := _cur_look_height - _tilt * 6.0
	look_at(Vector3(look_x, look_y, tp.z - _cur_look_ahead) + shake_offset * 2.0, Vector3.UP)
	# Slight camera lean with cornering speed (very small, keeps the horizon calm).
	var roll_target := clampf(_target.lateral_accel * 0.0011, -0.022, 0.022)
	if bumper_view:
		roll_target = 0.0
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-4.0 * delta))
	rotate_object_local(Vector3(0.0, 0.0, 1.0), _roll)

	# Field of view opens with speed and a little with full throttle.
	var speed_ratio := clampf(_target.speed / fov_reference_speed, 0.0, 1.0)
	var accel_kick := maxf(accel_n, 0.0) * 1.6
	var target_fov := lerpf(_cur_base_fov, _cur_max_fov, pow(speed_ratio, 1.25)) + accel_kick
	fov = lerpf(fov, target_fov, 1.0 - exp(-3.0 * delta))
