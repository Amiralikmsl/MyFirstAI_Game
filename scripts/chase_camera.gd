class_name ChaseCamera
extends Camera3D
## Third-person chase camera in the style of Traffic Racer.
## It sits behind and above the car, follows forward motion without lag, eases
## sideways, leans a little in fast corners and widens the view with speed.

@export var target_path: NodePath
@export var height := 4.1
@export var distance := 8.6
@export var look_ahead := 16.0
@export var look_height := 1.3
@export var base_fov := 64.0
@export var max_fov := 79.0
@export var fov_reference_speed := 60.0
## How much of the car's sideways motion the camera copies (0 = none, 1 = all).
@export var x_follow := 0.86
@export var look_x_follow := 0.74
@export var follow_smoothing := 9.0

var _target: PlayerCar
var _cam_x := 0.0
var _cam_y := 4.1
var _shake := 0.0
var _shake_time := 0.0
var _roll := 0.0


func _ready() -> void:
	process_priority = 20
	if target_path != NodePath():
		_target = get_node(target_path) as PlayerCar
	if _target != null:
		_cam_x = _target.position.x * x_follow
		_cam_y = height


## Adds a short camera shake (used on crashes).
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Snaps the camera behind the car (used when a run starts).
func reset_view() -> void:
	if _target == null:
		return
	_cam_x = _target.position.x * x_follow
	_cam_y = height
	_shake = 0.0
	_roll = 0.0
	fov = base_fov


func _process(delta: float) -> void:
	if _target == null:
		return
	delta = minf(delta, 0.05)
	var tp := _target.position
	var k := 1.0 - exp(-follow_smoothing * delta)
	_cam_x = lerpf(_cam_x, tp.x * x_follow, k)
	_cam_y = lerpf(_cam_y, height, k)

	# Forward motion is copied exactly so the car keeps its place on screen.
	_shake = move_toward(_shake, 0.0, delta * 1.7)
	_shake_time += delta * 46.0
	var shake_offset := Vector3.ZERO
	if _shake > 0.0:
		shake_offset = Vector3(sin(_shake_time * 1.3) * 0.4, sin(_shake_time * 1.9 + 1.0) * 0.35, 0.0) * _shake
	global_position = Vector3(_cam_x, _cam_y, tp.z + distance) + shake_offset
	var look_x := tp.x * look_x_follow + _target.steer_input * 0.9
	look_at(Vector3(look_x, look_height, tp.z - look_ahead) + shake_offset * 2.0, Vector3.UP)
	# Slight camera lean with cornering speed.
	var roll_target := clampf(_target.lateral_accel * 0.0016, -0.035, 0.035)
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-4.0 * delta))
	rotate_object_local(Vector3(0.0, 0.0, 1.0), _roll)

	var speed_ratio := clampf(_target.speed / fov_reference_speed, 0.0, 1.0)
	var target_fov := lerpf(base_fov, max_fov, pow(speed_ratio, 1.25))
	fov = lerpf(fov, target_fov, 1.0 - exp(-3.0 * delta))
