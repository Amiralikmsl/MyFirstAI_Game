class_name CarVisuals
extends RefCounted
## Builds low-poly cars out of shared box and cylinder meshes.
## Every car faces -Z, which is the driving direction.

enum Style { SEDAN, HATCHBACK, VAN, TRUCK }

const PLAYER_COLOR := Color(0.86, 0.1, 0.09)

const TRAFFIC_PALETTE: Array[Color] = [
	Color(0.93, 0.93, 0.91),
	Color(0.17, 0.19, 0.24),
	Color(0.72, 0.74, 0.77),
	Color(0.13, 0.32, 0.66),
	Color(0.74, 0.15, 0.12),
	Color(0.93, 0.64, 0.12),
	Color(0.2, 0.46, 0.32),
	Color(0.42, 0.22, 0.55),
	Color(0.1, 0.45, 0.58),
	Color(0.55, 0.55, 0.58),
]

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}


static func random_color() -> Color:
	return TRAFFIC_PALETTE[randi() % TRAFFIC_PALETTE.size()]


static func body_material(color: Color) -> StandardMaterial3D:
	var key := "body_" + color.to_html(false)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = 0.35
		m.roughness = 0.3
		_mats[key] = m
	return _mats[key]


static func _glass_material() -> StandardMaterial3D:
	if not _mats.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.07, 0.11, 0.17)
		m.metallic = 0.4
		m.roughness = 0.12
		_mats["glass"] = m
	return _mats["glass"]


static func _trim_material() -> StandardMaterial3D:
	if not _mats.has("trim"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.1, 0.1, 0.11)
		m.roughness = 0.7
		_mats["trim"] = m
	return _mats["trim"]


static func _cargo_material() -> StandardMaterial3D:
	if not _mats.has("cargo"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.87, 0.9)
		m.roughness = 0.75
		_mats["cargo"] = m
	return _mats["cargo"]


static func _tire_material() -> StandardMaterial3D:
	if not _mats.has("tire"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.05, 0.05, 0.06)
		m.roughness = 0.95
		_mats["tire"] = m
	return _mats["tire"]


static func _rim_material() -> StandardMaterial3D:
	if not _mats.has("rim"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.76, 0.78)
		m.metallic = 0.7
		m.roughness = 0.35
		_mats["rim"] = m
	return _mats["rim"]


static func _headlight_material() -> StandardMaterial3D:
	if not _mats.has("headlight"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.97, 0.85)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.95, 0.8)
		m.emission_energy_multiplier = 2.0
		_mats["headlight"] = m
	return _mats["headlight"]


static func _taillight_material() -> StandardMaterial3D:
	if not _mats.has("taillight"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 0.05, 0.05)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.1, 0.08)
		m.emission_energy_multiplier = 2.2
		_mats["taillight"] = m
	return _mats["taillight"]


static func _box_mesh(size: Vector3) -> BoxMesh:
	var key := "box_%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	if not _meshes.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[key] = bm
	return _meshes[key]


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _cylinder_mesh(radius: float, height: float, segments: int) -> CylinderMesh:
	var key := "cyl_%.3f_%.3f_%d" % [radius, height, segments]
	if not _meshes.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = height
		cm.radial_segments = segments
		cm.rings = 1
		_meshes[key] = cm
	return _meshes[key]


static func _add_wheel(root: Node3D, pos: Vector3, radius: float, width: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	root.add_child(pivot)
	var tire := MeshInstance3D.new()
	tire.mesh = _cylinder_mesh(radius, width, 10)
	tire.material_override = _tire_material()
	tire.rotation.z = PI * 0.5
	tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(tire)
	var rim := MeshInstance3D.new()
	rim.mesh = _cylinder_mesh(radius * 0.55, width + 0.03, 8)
	rim.material_override = _rim_material()
	rim.rotation.z = PI * 0.5
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(rim)
	return pivot


## Builds the car under `root` and returns its parts and collision half extents.
static func build_car(root: Node3D, style: int, color: Color, is_player: bool) -> Dictionary:
	var result := {
		"body_meshes": [],
		"wheels": [],
		"front_wheels": [],
		"wheel_radius": 0.34,
		"half_width": 0.9,
		"half_length": 2.15,
	}
	match style:
		Style.HATCHBACK:
			_build_hatchback(root, result)
		Style.VAN:
			_build_van(root, result)
		Style.TRUCK:
			_build_truck(root, result)
		_:
			_build_sedan(root, result)
	# Hull colour. The player has a fixed colour; traffic gets one per spawn.
	var body_mat := body_material(color)
	for mesh in result["body_meshes"]:
		(mesh as MeshInstance3D).material_override = body_mat
	return result


static func _add_wheel_pair(root: Node3D, result: Dictionary, x: float, z_front: float, z_rear: float, radius: float, width: float, y: float) -> void:
	for wx in [-x, x]:
		for wz in [z_front, z_rear]:
			var pivot := _add_wheel(root, Vector3(wx, y, wz), radius, width)
			result["wheels"].append(pivot)
			if wz < 0.0:
				result["front_wheels"].append(pivot)


static func _build_sedan(root: Node3D, result: Dictionary) -> void:
	var body: Array = result["body_meshes"]
	body.append(_add_box(root, Vector3(1.86, 0.5, 4.3), Vector3(0, 0.62, 0), null))
	body.append(_add_box(root, Vector3(1.5, 0.08, 1.75), Vector3(0, 1.31, 0.18), null))
	body.append(_add_box(root, Vector3(1.5, 0.06, 0.34), Vector3(0, 1.0, 2.02), null))
	_add_box(root, Vector3(1.62, 0.46, 2.2), Vector3(0, 1.06, 0.12), _glass_material(), false)
	_add_box(root, Vector3(1.9, 0.26, 0.32), Vector3(0, 0.42, -2.12), _trim_material(), false)
	_add_box(root, Vector3(1.9, 0.26, 0.32), Vector3(0, 0.42, 2.12), _trim_material(), false)
	_add_box(root, Vector3(0.07, 0.2, 0.22), Vector3(-0.62, 0.88, 2.0), _trim_material(), false)
	_add_box(root, Vector3(0.07, 0.2, 0.22), Vector3(0.62, 0.88, 2.0), _trim_material(), false)
	for sx in [-0.6, 0.6]:
		_add_box(root, Vector3(0.42, 0.13, 0.08), Vector3(sx, 0.72, -2.15), _headlight_material(), false)
		_add_box(root, Vector3(0.46, 0.12, 0.08), Vector3(sx, 0.74, 2.15), _taillight_material(), false)
	_add_wheel_pair(root, result, 0.84, -1.36, 1.38, 0.34, 0.26, 0.34)
	result["wheel_radius"] = 0.34
	result["half_width"] = 0.9
	result["half_length"] = 2.15


static func _build_hatchback(root: Node3D, result: Dictionary) -> void:
	var body: Array = result["body_meshes"]
	body.append(_add_box(root, Vector3(1.8, 0.52, 3.6), Vector3(0, 0.62, 0), null))
	body.append(_add_box(root, Vector3(1.48, 0.08, 1.6), Vector3(0, 1.36, 0.38), null))
	_add_box(root, Vector3(1.58, 0.5, 2.0), Vector3(0, 1.1, 0.3), _glass_material(), false)
	_add_box(root, Vector3(1.84, 0.26, 0.3), Vector3(0, 0.42, -1.76), _trim_material(), false)
	_add_box(root, Vector3(1.84, 0.26, 0.3), Vector3(0, 0.42, 1.76), _trim_material(), false)
	for sx in [-0.56, 0.56]:
		_add_box(root, Vector3(0.4, 0.13, 0.08), Vector3(sx, 0.72, -1.79), _headlight_material(), false)
		_add_box(root, Vector3(0.42, 0.12, 0.08), Vector3(sx, 0.76, 1.79), _taillight_material(), false)
	_add_wheel_pair(root, result, 0.8, -1.12, 1.14, 0.32, 0.24, 0.32)
	result["wheel_radius"] = 0.32
	result["half_width"] = 0.86
	result["half_length"] = 1.85


static func _build_van(root: Node3D, result: Dictionary) -> void:
	var body: Array = result["body_meshes"]
	body.append(_add_box(root, Vector3(2.0, 1.0, 4.9), Vector3(0, 0.92, 0), null))
	_add_box(root, Vector3(1.78, 0.44, 0.06), Vector3(0, 1.2, -2.47), _glass_material(), false)
	for sx in [-1.0, 1.0]:
		_add_box(root, Vector3(0.06, 0.36, 2.7), Vector3(sx, 1.2, -0.6), _glass_material(), false)
	_add_box(root, Vector3(2.04, 0.28, 0.3), Vector3(0, 0.42, -2.42), _trim_material(), false)
	_add_box(root, Vector3(2.04, 0.28, 0.3), Vector3(0, 0.42, 2.42), _trim_material(), false)
	for sx in [-0.66, 0.66]:
		_add_box(root, Vector3(0.4, 0.14, 0.08), Vector3(sx, 0.74, -2.45), _headlight_material(), false)
		_add_box(root, Vector3(0.22, 0.3, 0.08), Vector3(sx + 0.16, 0.95, 2.45), _taillight_material(), false)
	_add_wheel_pair(root, result, 0.9, -1.6, 1.62, 0.38, 0.28, 0.38)
	result["wheel_radius"] = 0.38
	result["half_width"] = 0.98
	result["half_length"] = 2.5


static func _build_truck(root: Node3D, result: Dictionary) -> void:
	var body: Array = result["body_meshes"]
	body.append(_add_box(root, Vector3(2.1, 1.5, 1.7), Vector3(0, 1.22, -1.9), null))
	_add_box(root, Vector3(2.0, 0.35, 5.4), Vector3(0, 0.72, 0.2), _trim_material(), false)
	_add_box(root, Vector3(2.3, 2.3, 3.5), Vector3(0, 1.85, 0.85), _cargo_material())
	_add_box(root, Vector3(1.8, 0.5, 0.06), Vector3(0, 1.58, -2.77), _glass_material(), false)
	for sx in [-1.06, 1.06]:
		_add_box(root, Vector3(0.05, 0.42, 0.9), Vector3(sx, 1.6, -2.0), _glass_material(), false)
	_add_box(root, Vector3(2.14, 0.3, 0.24), Vector3(0, 0.5, -2.76), _trim_material(), false)
	for sx in [-0.72, 0.72]:
		_add_box(root, Vector3(0.36, 0.16, 0.08), Vector3(sx, 0.72, -2.76), _headlight_material(), false)
		_add_box(root, Vector3(0.3, 0.16, 0.06), Vector3(sx + 0.14, 0.82, 2.61), _taillight_material(), false)
	for wx in [-0.95, 0.95]:
		for wz in [-1.85, 1.35, 2.35]:
			var pivot := _add_wheel(root, Vector3(wx, 0.44, wz), 0.44, 0.32)
			result["wheels"].append(pivot)
			if wz < 0.0:
				result["front_wheels"].append(pivot)
	result["wheel_radius"] = 0.44
	result["half_width"] = 1.1
	result["half_length"] = 2.8
