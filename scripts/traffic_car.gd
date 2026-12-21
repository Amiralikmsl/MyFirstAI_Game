class_name TrafficCar
extends Node3D
## One pooled traffic car. It drifts forward along -Z in its lane at its own
## speed. The TrafficManager decides when it is active and where it goes.

var active := false
var lane := 0
var speed := 0.0
var target_x := 0.0
var half_width := 0.9
var half_length := 2.1
var passed := false
var lane_change_cooldown := 0.0

var _wheels: Array[Node3D] = []
var _wheel_radius := 0.34
var _body_meshes: Array[MeshInstance3D] = []


## Builds the car model once, when the pool slot is created.
func setup(style: int) -> void:
	var parts := CarVisuals.build_car(self, style, Color.WHITE, false)
	_wheels.assign(parts["wheels"])
	_body_meshes.assign(parts["body_meshes"])
	_wheel_radius = parts["wheel_radius"]
	half_width = parts["half_width"]
	half_length = parts["half_length"]
	visible = false


## Takes the car from the pool and places it on the road.
func activate(new_lane: int, z: float, p_speed: float, color: Color) -> void:
	lane = new_lane
	target_x = GameConfig.lane_x(lane)
	speed = p_speed
	position = Vector3(target_x, 0.0, z)
	rotation = Vector3.ZERO
	passed = false
	lane_change_cooldown = randf_range(3.0, 9.0)
	active = true
	visible = true
	var body_mat := CarVisuals.body_material(color)
	for mesh in _body_meshes:
		mesh.material_override = body_mat


## Returns the car to the pool.
func deactivate() -> void:
	active = false
	visible = false


func tick(delta: float) -> void:
	position.z -= speed * delta
	position.x = move_toward(position.x, target_x, 9.0 * delta)
	var spin := speed * delta / _wheel_radius
	for pivot in _wheels:
		pivot.rotation.x = fmod(pivot.rotation.x - spin, TAU)
