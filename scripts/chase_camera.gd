class_name ChaseCamera
extends Camera3D
## Third-person chase camera in the style of Traffic Racer.
## It sits behind and above the car, follows forward motion without lag, and
## eases sideways so the car stays near the bottom-centre of the screen.

@export var target_path: NodePath
@export var height := 4.1
@export var distance := 8.6
@export var look_ahead := 16.0
@export var look_height := 1.3
@export var base_fov := 64.0
@export var max_fov := 76.0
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


func _ready() -> void:
	if target_path != NodePath():
		_target = get_node(target_path) as PlayerCar
	if _target != null:
		_cam_x = _target.position.x * x_follow
	_cam_y = height


## Adds a short camera shake (used on a crash).
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(delta: float) -> void:
	if _target == null:
		return
	delta = minf(delta, 0.05)
	var tp := _target.position
	var k := 1.0 - exp(-follow_smoothing * delta)
	_cam_x = lerpf(_cam_x, tp.x * x_follow, k)
	_cam_y = lerpf(_cam_y, height, k)

	# Forward motion is copied exactly so the car keeps its place on screen.
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_shake_time += delta * 45.0
	var shake_offset := Vector3.ZERO
	if _shake > 0.0:
		shake_offset = Vector3(sin(_shake_time * 1.3) * 0.35, sin(_shake_time * 1.9 + 1.0) * 0.3, 0.0) * _shake
	global_position = Vector3(_cam_x, _cam_y, tp.z + distance) + shake_offset
	look_at(Vector3(tp.x * look_x_follow, look_height, tp.z - look_ahead) + shake_offset * 2.0, Vector3.UP)

	var speed_ratio := clampf(_target.speed / fov_reference_speed, 0.0, 1.0)
	var target_fov := lerpf(base_fov, max_fov, speed_ratio)
	fov = lerpf(fov, target_fov, 1.0 - exp(-3.0 * delta))
