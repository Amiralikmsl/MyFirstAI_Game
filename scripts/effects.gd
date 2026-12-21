class_name Effects
extends Node3D
## Pooled collision effects: sparks, smoke bursts and a short flash light.
## All emitters are created once and reused, so crashes never allocate.

const BURST_COUNT := 4

var _spark_bursts: Array[CPUParticles3D] = []
var _smoke_bursts: Array[CPUParticles3D] = []
var _flash: OmniLight3D
var _flash_energy := 0.0
var _next := 0


func _ready() -> void:
	for i in BURST_COUNT:
		_spark_bursts.append(_make_burst(true))
		_smoke_bursts.append(_make_burst(false))
	_flash = OmniLight3D.new()
	_flash.name = "CrashFlash"
	_flash.light_color = Color(1.0, 0.72, 0.38)
	_flash.omni_range = 12.0
	_flash.light_energy = 0.0
	_flash.shadow_enabled = false
	_flash.visible = false
	add_child(_flash)


func _make_burst(sparks: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.20, 0.20) if sparks else Vector2(0.9, 0.9)
	quad.material = CarVisuals._spark_material() if sparks else CarVisuals._smoke_material()
	p.mesh = quad
	p.amount = 22 if sparks else 12
	p.lifetime = 0.55 if sparks else 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 75.0 if sparks else 50.0
	p.gravity = Vector3(0, -9.5, 0) if sparks else Vector3(0, 0.8, 0)
	p.initial_velocity_min = 3.0 if sparks else 0.8
	p.initial_velocity_max = 11.0 if sparks else 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color = Color(1.0, 0.78, 0.36, 1.0) if sparks else Color(0.62, 0.62, 0.66, 0.55)
	add_child(p)
	return p


## Plays a burst of sparks and a dust cloud at a collision point.
func crash(pos: Vector3, strength: float) -> void:
	var power := clampf(strength / 14.0, 0.45, 1.6)
	var spark := _spark_bursts[_next]
	var smoke := _smoke_bursts[_next]
	_next = (_next + 1) % BURST_COUNT
	spark.global_position = pos
	spark.initial_velocity_max = 11.0 * power
	spark.restart()
	spark.emitting = true
	smoke.global_position = pos
	smoke.initial_velocity_max = 3.0 * power
	smoke.restart()
	smoke.emitting = true
	_flash.global_position = pos + Vector3(0, 0.6, 0)
	_flash.light_energy = 2.4 * power
	_flash.visible = true
	_flash_energy = _flash.light_energy


func _process(delta: float) -> void:
	if _flash_energy > 0.0:
		_flash_energy = move_toward(_flash_energy, 0.0, delta * 16.0)
		_flash.light_energy = _flash_energy
		if _flash_energy <= 0.0:
			_flash.visible = false
