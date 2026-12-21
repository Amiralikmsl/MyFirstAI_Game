class_name CarVisuals
extends RefCounted
## Builds procedural 3D vehicles for the game.
##
## Iranian cars (Peugeot 206, Pars, 405, Samand, Dena, Pride, Tiba, Quick,
## Renault Tondar 90) are lofted from their own silhouette sections, so each
## one has its own roof line, hood, trunk/hatch, ride height and light layout.
## Utility traffic vehicles (van, truck, bus) are built from shaped boxes.
## Every vehicle faces -Z (driving direction). All meshes and materials are
## cached and shared, so building a car never leaks and recycling is cheap.

const PLAYER_COLOR := Color(0.86, 0.1, 0.09)

const TRAFFIC_PALETTE: Array[Color] = [
	Color(0.93, 0.93, 0.91), Color(0.17, 0.19, 0.24), Color(0.72, 0.74, 0.77),
	Color(0.13, 0.32, 0.66), Color(0.74, 0.15, 0.12), Color(0.93, 0.64, 0.12),
	Color(0.2, 0.46, 0.32), Color(0.42, 0.22, 0.55), Color(0.1, 0.45, 0.58),
	Color(0.55, 0.55, 0.58),
]

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}
static var _lofts: Dictionary = {}


static func random_color() -> Color:
	return TRAFFIC_PALETTE[randi() % TRAFFIC_PALETTE.size()]


static func random_color_for(kind: String) -> Color:
	var colors: Array = CarDatabase.get_spec(kind)["colors"]
	return colors[randi() % colors.size()]


# --- Materials ----------------------------------------------------------

static func body_material(color: Color) -> StandardMaterial3D:
	var key := "body_" + color.to_html(false)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = 0.5
		m.roughness = 0.22
		m.clearcoat_enabled = true
		m.clearcoat = 0.7
		m.clearcoat_roughness = 0.1
		m.cull_mode = BaseMaterial3D.CULL_BACK
		_mats[key] = m
	return _mats[key]


# --- Soft contact shadow under every car ----------------------------------

static func _shadow_texture() -> ImageTexture:
	if not _mats.has("shadow_tex"):
		var size := 48
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				var dx := (float(x) + 0.5) / float(size) * 2.0 - 1.0
				var dy := (float(y) + 0.5) / float(size) * 2.0 - 1.0
				var d := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
				var a := pow(1.0 - d, 1.6)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		img.generate_mipmaps()
		_mats["shadow_tex"] = ImageTexture.create_from_image(img)
	return _mats["shadow_tex"]


static func _shadow_material() -> StandardMaterial3D:
	if not _mats.has("shadow_mat"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.0, 0.0, 0.0, 0.52)
		m.albedo_texture = _shadow_texture()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		_mats["shadow_mat"] = m
	return _mats["shadow_mat"]


static func _shadow_mesh() -> PlaneMesh:
	if not _meshes.has("contact_shadow"):
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 1.0)
		_meshes["contact_shadow"] = pm
	return _meshes["contact_shadow"]


static func _glass_material() -> StandardMaterial3D:
	if not _mats.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.05, 0.09, 0.14)
		m.metallic = 0.72
		m.roughness = 0.05
		m.clearcoat_enabled = true
		m.clearcoat = 0.9
		_mats["glass"] = m
	return _mats["glass"]


static func _trim_material() -> StandardMaterial3D:
	if not _mats.has("trim"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.09, 0.09, 0.1)
		m.roughness = 0.72
		_mats["trim"] = m
	return _mats["trim"]


static func _chrome_material() -> StandardMaterial3D:
	if not _mats.has("chrome"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.87, 0.9)
		m.metallic = 0.92
		m.roughness = 0.16
		_mats["chrome"] = m
	return _mats["chrome"]


static func _cargo_material() -> StandardMaterial3D:
	if not _mats.has("cargo"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.87, 0.9)
		m.roughness = 0.65
		m.metallic = 0.15
		_mats["cargo"] = m
	return _mats["cargo"]


static func _tire_material() -> StandardMaterial3D:
	if not _mats.has("tire"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.045, 0.045, 0.05)
		m.roughness = 0.95
		_mats["tire"] = m
	return _mats["tire"]


static func _rim_material() -> StandardMaterial3D:
	if not _mats.has("rim"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.78, 0.8, 0.83)
		m.metallic = 0.85
		m.roughness = 0.28
		_mats["rim"] = m
	return _mats["rim"]


static func _hub_material() -> StandardMaterial3D:
	if not _mats.has("hub"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.25, 0.26, 0.28)
		m.metallic = 0.6
		m.roughness = 0.4
		_mats["hub"] = m
	return _mats["hub"]


static func headlight_material() -> StandardMaterial3D:
	if not _mats.has("headlight"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.98, 0.9)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.96, 0.84)
		m.emission_energy_multiplier = 2.4
		m.roughness = 0.2
		_mats["headlight"] = m
	return _mats["headlight"]


static func taillight_material(brake: bool) -> StandardMaterial3D:
	var key := "taillight_on" if brake else "taillight_off"
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.12, 0.08) if brake else Color(0.55, 0.05, 0.05)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.16, 0.08) if brake else Color(0.9, 0.08, 0.06)
		m.emission_energy_multiplier = 5.5 if brake else 1.7
		m.roughness = 0.25
		_mats[key] = m
	return _mats[key]


static func _plate_material() -> StandardMaterial3D:
	if not _mats.has("plate"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.95, 0.9)
		m.roughness = 0.5
		_mats["plate"] = m
	return _mats["plate"]


static func _smoke_material() -> StandardMaterial3D:
	if not _mats.has("smoke"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.62, 0.64, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		_mats["smoke"] = m
	return _mats["smoke"]


static func _spark_material() -> StandardMaterial3D:
	if not _mats.has("spark"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.72, 0.28)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.15)
		m.emission_energy_multiplier = 2.5
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		_mats["spark"] = m
	return _mats["spark"]


# --- Mesh helpers -------------------------------------------------------

static func _box_mesh(size: Vector3) -> BoxMesh:
	var key := "box_%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	if not _meshes.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[key] = bm
	return _meshes[key]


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


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, shadow := true, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, segments := 10, rot := Vector3.ZERO, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _cylinder_mesh(radius, height, segments)
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# --- Lofted body mesh ---------------------------------------------------

## Builds a closed car-body shell from cross sections ordered from front
## (smallest z) to rear. Each section is [z, half_width_bottom, half_width_top,
## y_bottom, y_top]. The hexagon ring gives a chamfered, rounded car section.
static func _loft(key: String, sections: Array) -> ArrayMesh:
	if _lofts.has(key):
		return _lofts[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_count := 6
	var rings: Array = []
	for sec in sections:
		var z: float = sec[0]
		var xb: float = sec[1]
		var xt: float = sec[2]
		var yb: float = sec[3]
		var yt: float = sec[4]
		var xm: float = maxf(xb, xt) + 0.015
		var ym: float = yb + (yt - yb) * 0.55
		rings.append([
			Vector3(-xb, yb, z), Vector3(xb, yb, z), Vector3(xm, ym, z),
			Vector3(xt, yt, z), Vector3(-xt, yt, z), Vector3(-xm, ym, z),
		])
	var n := rings.size()
	# Precompute smooth outward normals for every ring vertex.
	var normals: Array = []
	for s in n:
		var ring: Array = rings[s]
		var prev_ring: Array = rings[maxi(0, s - 1)]
		var next_ring: Array = rings[mini(n - 1, s + 1)]
		var row: Array = []
		for k in ring_count:
			var p: Vector3 = ring[k]
			var t_ring: Vector3 = ring[(k + 1) % ring_count] - ring[(k + ring_count - 1) % ring_count]
			var t_z: Vector3 = next_ring[k] - prev_ring[k]
			var nrm := t_ring.cross(t_z)
			if nrm.length_squared() < 1e-10:
				nrm = Vector3(p.x, p.y - (p.y * 0.5), 0.0)
			nrm = nrm.normalized()
			if nrm.dot(Vector3(p.x, p.y - 0.45, 0.0)) < 0.0:
				nrm = -nrm
			row.append(nrm)
		normals.append(row)
	for s in n - 1:
		for k in ring_count:
			var k2 := (k + 1) % ring_count
			var a: Vector3 = rings[s][k]
			var b: Vector3 = rings[s][k2]
			var c: Vector3 = rings[s + 1][k2]
			var d: Vector3 = rings[s + 1][k]
			var na: Vector3 = normals[s][k]
			var nb: Vector3 = normals[s][k2]
			var nc: Vector3 = normals[s + 1][k2]
			var nd: Vector3 = normals[s + 1][k]
			_tri(st, a, b, c, na, nb, nc)
			_tri(st, a, c, d, na, nc, nd)
	# Front cap (faces -Z) and rear cap (faces +Z).
	_cap(st, rings[0], Vector3(0, 0, -1))
	_cap(st, rings[n - 1], Vector3(0, 0, 1))
	var mesh := st.commit()
	_lofts[key] = mesh
	return mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)


static func _cap(st: SurfaceTool, ring: Array, normal: Vector3) -> void:
	var center := Vector3.ZERO
	for p in ring:
		center += p
	center /= float(ring.size())
	for k in ring.size():
		var p0: Vector3 = ring[k]
		var p1: Vector3 = ring[(k + 1) % ring.size()]
		if normal.z < 0.0:
			_tri(st, center, p1, p0, normal, normal, normal)
		else:
			_tri(st, center, p0, p1, normal, normal, normal)


# --- Wheels -------------------------------------------------------------

static func _add_wheel(root: Node3D, pos: Vector3, radius: float, width: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	root.add_child(pivot)
	# Tire (cylinder axis along X).
	_add_cyl(pivot, radius, width, Vector3.ZERO, _tire_material(), 12, Vector3(0, 0, PI * 0.5), true)
	# Alloy rim and hub.
	_add_cyl(pivot, radius * 0.62, width + 0.02, Vector3.ZERO, _rim_material(), 10, Vector3(0, 0, PI * 0.5), false)
	_add_cyl(pivot, radius * 0.26, width + 0.045, Vector3.ZERO, _hub_material(), 6, Vector3(0, 0, PI * 0.5), false)
	# Five spokes give the wheel visible rotation.
	for i in 5:
		var ang := float(i) * TAU / 5.0
		var offset := Vector3(0.0, cos(ang), sin(ang)) * radius * 0.36
		_add_box(pivot, Vector3(width + 0.03, radius * 0.14, radius * 0.5), offset, _rim_material(), false).rotation.x = ang
	return pivot


static func _add_wheel_pair(root: Node3D, result: Dictionary, x: float, z_front: float, z_rear: float, radius: float, width: float) -> void:
	for wx in [-x, x]:
		for wz in [z_front, z_rear]:
			var pivot := _add_wheel(root, Vector3(wx, radius, wz), radius, width)
			result["wheels"].append(pivot)
			if wz < 0.0:
				result["front_wheels"].append(pivot)


# --- Public builder -----------------------------------------------------

## Builds the vehicle under `root` and returns its parts and collision half extents.
static func build_car(root: Node3D, kind: String, color: Color, _is_player: bool) -> Dictionary:
	var result := {
		"body_meshes": [],
		"body_root": null,
		"wheels": [],
		"front_wheels": [],
		"brake_lights": [],
		"wheel_radius": 0.32,
		"half_width": 0.9,
		"half_length": 2.1,
		"height": 1.45,
		"mass": 1000.0,
		"wheelbase": 2.6,
		"front_axle_z": -1.3,
		"rear_axle_z": 1.3,
	}
	var body_root := Node3D.new()
	body_root.name = "Body"
	root.add_child(body_root)
	result["body_root"] = body_root
	var spec := CarDatabase.get_spec(kind)
	match kind:
		"van":
			_build_van(root, body_root, spec, result)
		"truck":
			_build_truck(root, body_root, spec, result)
		"bus":
			_build_bus(root, body_root, spec, result)
		_:
			_build_passenger_car(root, body_root, kind, spec, result)
	var body_mat := body_material(color)
	for mesh in result["body_meshes"]:
		(mesh as MeshInstance3D).material_override = body_mat
	# Taillights start at normal brightness.
	set_brake_lights(result["brake_lights"], false)
	# Soft contact shadow on the asphalt (cheap, works on every device).
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	shadow.mesh = _shadow_mesh()
	shadow.material_override = _shadow_material()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = Vector3(0.0, 0.03, 0.0)
	shadow.scale = Vector3(float(result["half_width"]) * 2.7, 1.0, float(result["half_length"]) * 2.25)
	root.add_child(shadow)
	return result


static func set_brake_lights(lights: Array, on: bool) -> void:
	var mat := taillight_material(on)
	for item in lights:
		if is_instance_valid(item):
			(item as MeshInstance3D).material_override = mat


static func repaint(body_meshes: Array, color: Color) -> void:
	var mat := body_material(color)
	for mesh in body_meshes:
		if is_instance_valid(mesh):
			(mesh as MeshInstance3D).material_override = mat


# --- Iranian passenger cars ---------------------------------------------

static func _build_passenger_car(root: Node3D, body: Node3D, kind: String, spec: Dictionary, result: Dictionary) -> void:
	var paint: Array = result["body_meshes"]
	var lights: Array = result["brake_lights"]
	var L := float(spec["length"])
	var W := float(spec["width"])
	var H := float(spec["height"])
	var wb := float(spec["wheelbase"])
	var r := float(spec["wheel_radius"])
	var ride := float(spec["ride"])
	var hatch := bool(spec["hatch"])
	var front_z := -L * 0.5
	var rear_z := L * 0.5
	var overhang := L - wb
	var front_overhang := overhang * 0.46
	var rear_overhang := overhang - front_overhang
	var z_front_axle := front_z + front_overhang
	var z_rear_axle := rear_z - rear_overhang
	var hz := front_z + float(spec["hood"])
	var belt_y := ride + (H - ride) * 0.60
	var hood_y := belt_y - (H - ride) * 0.07
	var nose_top := ride + (hood_y - ride) * 0.82
	var hood_front := lerpf(nose_top, hood_y, 0.5)
	var cabin_rear_z := (rear_z - 0.14) if hatch else (rear_z - float(spec.get("trunk", 0.9)))
	cabin_rear_z = maxf(cabin_rear_z, hz + 1.0)
	var c1 := hz + (cabin_rear_z - hz) * 0.28
	var c2 := hz + (cabin_rear_z - hz) * 0.68
	var sweep := minf(0.18, L * 0.045)

	# --- Lower painted body shell ---
	var lower: Array = [
		[front_z, W * 0.33, W * 0.30, ride + 0.10, nose_top],
		[front_z + sweep, W * 0.46, W * 0.43, ride + 0.02, hood_front],
		[hz, W * 0.50, W * 0.465, ride, hood_y],
		[c1, W * 0.50, W * 0.49, ride, belt_y],
		[c2, W * 0.50, W * 0.49, ride, belt_y],
		[cabin_rear_z, W * 0.495, W * 0.47, ride, belt_y],
	]
	if hatch:
		lower.append([rear_z - 0.07, W * 0.49, W * 0.45, ride + 0.03, belt_y - 0.04])
		lower.append([rear_z, W * 0.45, W * 0.41, ride + 0.10, belt_y - 0.08])
	else:
		lower.append([cabin_rear_z + (rear_z - cabin_rear_z) * 0.5, W * 0.495, W * 0.47, ride + 0.005, belt_y - 0.015])
		lower.append([rear_z - 0.16, W * 0.48, W * 0.44, ride + 0.02, belt_y - 0.03])
		lower.append([rear_z, W * 0.45, W * 0.41, ride + 0.10, belt_y - 0.07])
	var lower_mi := MeshInstance3D.new()
	lower_mi.mesh = _loft("lower_" + kind, lower)
	lower_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(lower_mi)
	paint.append(lower_mi)

	# --- Greenhouse (glass) with painted roof cap ---
	var roof_y := H
	var gw_base := W * 0.465
	var gw_top := W * 0.355
	var cabin_len := cabin_rear_z - hz
	var roof_frac := float(spec["roof_frac"])
	var roof_len := cabin_len * roof_frac
	var ws_run := maxf(0.35, (cabin_len - roof_len) * 0.58)
	var ws_top_z := minf(hz + ws_run, cabin_rear_z - 0.25)
	var roof_back_z := maxf(ws_top_z + 0.45, minf(cabin_rear_z - 0.18, ws_top_z + roof_len))
	var rear_glass_y := belt_y + (0.07 if hatch else 0.02)
	var green: Array = [
		[hz, gw_base * 0.93, gw_base * 0.85, belt_y - 0.02, belt_y + 0.012],
		[ws_top_z, gw_base, gw_top, belt_y - 0.01, roof_y - 0.035],
		[roof_back_z, gw_base, gw_top, belt_y - 0.01, roof_y - 0.035],
		[cabin_rear_z, gw_base * 0.95, gw_base * 0.86, belt_y - 0.02, rear_glass_y],
	]
	var glass_mi := MeshInstance3D.new()
	glass_mi.mesh = _loft("green_" + kind, green)
	glass_mi.material_override = _glass_material()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(glass_mi)
	# Painted roof panel.
	paint.append(_add_box(body, Vector3(gw_top * 2.0 + 0.07, 0.065, roof_back_z - ws_top_z + 0.10),
		Vector3(0, roof_y - 0.028, (ws_top_z + roof_back_z) * 0.5), null))
	# Side roof rails and B pillars frame the windows.
	for sx in [-1.0, 1.0]:
		paint.append(_add_box(body, Vector3(0.055, 0.06, roof_back_z - ws_top_z + 0.04),
			Vector3(sx * (gw_top + 0.005), roof_y - 0.075, (ws_top_z + roof_back_z) * 0.5), null, false))
		_add_box(body, Vector3(0.045, roof_y - belt_y - 0.08, 0.10),
			Vector3(sx * (gw_base + 0.002), belt_y + (roof_y - belt_y) * 0.48, (ws_top_z + roof_back_z) * 0.5),
			_trim_material(), false)
		# Door mirrors (body colour).
		paint.append(_add_box(body, Vector3(0.15, 0.085, 0.11),
			Vector3(sx * (W * 0.5 + 0.055), belt_y + 0.045, hz - 0.06), null, false))
		# Chrome window trim along the beltline.
		_add_box(body, Vector3(0.03, 0.028, cabin_len * 0.92),
			Vector3(sx * (gw_base + 0.042), belt_y + 0.012, (hz + cabin_rear_z) * 0.5),
			_chrome_material(), false)
		# Body-colour door handles.
		for hz_pos in [c1, c2]:
			_add_box(body, Vector3(0.035, 0.038, 0.17),
				Vector3(sx * (W * 0.5 + 0.012), belt_y - 0.07, hz_pos), _chrome_material(), false)

	# --- Bumpers, trim, grille, plate ---
	_add_box(body, Vector3(W * 0.86, 0.11, 0.07), Vector3(0, ride + 0.14, rear_z - 0.015), _trim_material(), false)
	_add_box(body, Vector3(W * 0.84, 0.11, 0.07), Vector3(0, ride + 0.14, front_z + 0.015), _trim_material(), false)
	_add_box(body, Vector3(0.36, 0.11, 0.025), Vector3(0, ride + 0.31, rear_z + 0.005), _plate_material(), false)
	_add_box(body, Vector3(0.36, 0.11, 0.025), Vector3(0, ride + 0.24, front_z - 0.005), _plate_material(), false)
	# Front grille.
	var grille_y := ride + (nose_top - ride) * 0.42
	match str(spec.get("grille", "slit")):
		"chrome_slit":
			_add_box(body, Vector3(W * 0.36, 0.13, 0.055), Vector3(0, grille_y, front_z - 0.005), _trim_material(), false)
			_add_box(body, Vector3(W * 0.36, 0.035, 0.07), Vector3(0, grille_y + 0.035, front_z - 0.008), _chrome_material(), false)
			_add_box(body, Vector3(W * 0.36, 0.03, 0.07), Vector3(0, grille_y - 0.035, front_z - 0.008), _chrome_material(), false)
		_:
			_add_box(body, Vector3(W * 0.32, 0.10, 0.06), Vector3(0, grille_y, front_z - 0.002), _trim_material(), false)
			_add_box(body, Vector3(W * 0.34, 0.03, 0.065), Vector3(0, grille_y + 0.025, front_z - 0.005), _chrome_material(), false)
	# Lower front air intake.
	_add_box(body, Vector3(W * 0.52, 0.10, 0.06), Vector3(0, ride + 0.20, front_z + 0.004), _trim_material(), false)

	# --- Headlights (flush in the front fascia) ---
	var head_y := ride + (nose_top - ride) * 0.76
	var head_z := front_z + sweep * 0.85
	var head_style := str(spec.get("head_style", "swept"))
	for sx in [-1.0, 1.0]:
		match head_style:
			"round":
				var hr := minf(0.10, W * 0.062)
				_add_cyl(body, hr, 0.08, Vector3(sx * (W * 0.40 - hr), head_y, head_z),
					headlight_material(), 12, Vector3(PI * 0.5, 0, 0), false)
			"rect":
				var hw := W * 0.21
				_add_box(body, Vector3(hw, 0.12, 0.07), Vector3(sx * (W * 0.43 - hw * 0.5), head_y, head_z),
					headlight_material(), false)
			_:
				var hw := W * 0.21
				_add_box(body, Vector3(hw, 0.10, 0.07), Vector3(sx * (W * 0.43 - hw * 0.5), head_y, head_z),
					headlight_material(), false, sx * 0.20)

	# --- Taillights ---
	var tail_style := str(spec.get("tail_style", "horizontal"))
	var tw := float(spec["tail_w"])
	var th := float(spec["tail_h"])
	var ty := clampf(float(spec["tail_y"]), ride + 0.42, belt_y - 0.10 - th * 0.5)
	var tail_z := rear_z + 0.012
	for sx in [-1.0, 1.0]:
		var mi: MeshInstance3D
		match tail_style:
			"vertical":
				mi = _add_box(body, Vector3(tw, th, 0.07), Vector3(sx * (W * 0.45 - tw * 0.5 - 0.02), ty, tail_z),
					taillight_material(false), false)
			"compact":
				mi = _add_box(body, Vector3(tw, th, 0.07), Vector3(sx * (W * 0.40 - tw * 0.5), ty, tail_z),
					taillight_material(false), false)
			"wide":
				mi = _add_box(body, Vector3(tw, th, 0.07), Vector3(sx * (W * 0.45 - tw * 0.5 - 0.02), ty, tail_z),
					taillight_material(false), false, sx * 0.08)
			_:
				mi = _add_box(body, Vector3(tw, th, 0.07), Vector3(sx * (W * 0.45 - tw * 0.5 - 0.03), ty, tail_z),
					taillight_material(false), false)
		lights.append(mi)
	if tail_style == "wide":
		_add_box(body, Vector3(W * 0.40, th * 0.45, 0.04), Vector3(0, ty, tail_z), _trim_material(), false)
	elif tail_style == "horizontal":
		_add_box(body, Vector3(W * 0.62, 0.03, 0.04), Vector3(0, ty, tail_z), _chrome_material(), false)
	# High-mount brake light at the top of the rear glass.
	if hatch:
		_add_box(body, Vector3(W * 0.22, 0.035, 0.04), Vector3(0, roof_y - 0.09, roof_back_z + 0.02), taillight_material(false), false)
	# Rear exhaust tip.
	_add_cyl(body, 0.035, 0.14, Vector3(W * 0.22, ride + 0.06, rear_z - 0.03), _chrome_material(), 8, Vector3(PI * 0.5, 0, 0), false)

	# --- Wheels ---
	var wheel_x := W * 0.5 - 0.09
	var wheel_width := clampf(W * 0.16, 0.2, 0.29)
	result["wheel_radius"] = r
	_add_wheel_pair(root, result, wheel_x, z_front_axle, z_rear_axle, r, wheel_width)
	result["half_width"] = W * 0.5
	result["half_length"] = L * 0.5
	result["height"] = H
	result["mass"] = float(spec["mass"])
	result["wheelbase"] = wb
	result["front_axle_z"] = z_front_axle
	result["rear_axle_z"] = z_rear_axle


# --- Utility traffic vehicles -------------------------------------------

static func _build_van(root: Node3D, body: Node3D, spec: Dictionary, result: Dictionary) -> void:
	var paint: Array = result["body_meshes"]
	var lights: Array = result["brake_lights"]
	var L := float(spec["length"])
	var W := float(spec["width"])
	var H := float(spec["height"])
	var r := float(spec["wheel_radius"])
	var ride := float(spec["ride"])
	var front_z := -L * 0.5
	var rear_z := L * 0.5
	paint.append(_add_box(body, Vector3(W, 1.15, L), Vector3(0, ride + 0.58, 0), null))
	paint.append(_add_box(body, Vector3(W * 0.96, H - 1.35, L * 0.94), Vector3(0, ride + 1.15 + (H - 1.45) * 0.5, 0.12), null))
	# Sloped nose panel.
	paint.append(_add_box(body, Vector3(W * 0.9, 0.34, 0.7), Vector3(0, ride + 0.98, front_z + 0.12), null))
	# Windshield and cab side windows.
	_add_box(body, Vector3(W * 0.82, 0.6, 0.06), Vector3(0, ride + 1.42, front_z + 0.28), _glass_material(), false).rotation.x = -0.32
	for sx in [-1.0, 1.0]:
		_add_box(body, Vector3(0.05, 0.5, 1.0), Vector3(sx * W * 0.485, ride + 1.42, front_z + 1.05), _glass_material(), false)
		_add_box(body, Vector3(0.05, 0.5, 1.2), Vector3(sx * W * 0.47, ride + 1.42, 0.25), _glass_material(), false)
		paint.append(_add_box(body, Vector3(0.15, 0.1, 0.12), Vector3(sx * (W * 0.5 + 0.08), ride + 1.35, front_z + 0.55), null, false))
	_add_box(body, Vector3(W * 0.9, 0.36, 0.5), Vector3(0, ride + 1.22, rear_z - 0.08), _glass_material(), false)
	_add_box(body, Vector3(W * 0.95, 0.2, 0.12), Vector3(0, ride + 0.35, front_z - 0.02), _trim_material(), false)
	_add_box(body, Vector3(W * 0.97, 0.2, 0.12), Vector3(0, ride + 0.35, rear_z + 0.02), _trim_material(), false)
	_add_box(body, Vector3(0.38, 0.12, 0.03), Vector3(0, ride + 0.62, rear_z + 0.07), _plate_material(), false)
	for sx in [-0.68, 0.68]:
		_add_box(body, Vector3(0.38, 0.15, 0.07), Vector3(sx, ride + 0.85, front_z - 0.02), headlight_material(), false)
		lights.append(_add_box(body, Vector3(0.2, 0.34, 0.07), Vector3(sx + 0.12, ride + 0.95, rear_z + 0.06), taillight_material(false), false))
	var z_front := front_z + 1.0
	var z_rear := rear_z - 1.15
	result["wheel_radius"] = r
	_add_wheel_pair(root, result, W * 0.46, z_front, z_rear, r, 0.28)
	result["half_width"] = W * 0.5
	result["half_length"] = L * 0.5
	result["height"] = H
	result["mass"] = float(spec["mass"])
	result["wheelbase"] = absf(z_rear - z_front)
	result["front_axle_z"] = z_front
	result["rear_axle_z"] = z_rear


static func _build_truck(root: Node3D, body: Node3D, spec: Dictionary, result: Dictionary) -> void:
	var paint: Array = result["body_meshes"]
	var lights: Array = result["brake_lights"]
	var L := float(spec["length"])
	var W := float(spec["width"])
	var H := float(spec["height"])
	var r := float(spec["wheel_radius"])
	var ride := float(spec["ride"])
	var front_z := -L * 0.5
	var rear_z := L * 0.5
	# Chassis rail.
	_add_box(body, Vector3(W * 0.82, 0.34, L * 0.96), Vector3(0, ride + 0.34, 0.0), _trim_material(), false)
	# Cab.
	var cab_len := 1.95
	var cab_z := front_z + cab_len * 0.5 + 0.08
	paint.append(_add_box(body, Vector3(W * 0.92, H - ride - 0.85, cab_len), Vector3(0, ride + 0.55 + (H - ride - 0.85) * 0.5, cab_z), null))
	paint.append(_add_box(body, Vector3(W * 0.88, 0.5, 0.55), Vector3(0, ride + 0.9, front_z + 0.22), null))
	_add_box(body, Vector3(W * 0.8, 0.62, 0.06), Vector3(0, ride + 1.62, front_z + 0.30), _glass_material(), false).rotation.x = -0.2
	for sx in [-1.0, 1.0]:
		_add_box(body, Vector3(0.05, 0.5, 0.95), Vector3(sx * W * 0.465, ride + 1.62, cab_z - 0.1), _glass_material(), false)
		paint.append(_add_box(body, Vector3(0.16, 0.12, 0.12), Vector3(sx * (W * 0.5 + 0.14), ride + 1.6, front_z + 0.65), null, false))
	# Cargo box.
	var cargo_len := L - cab_len - 0.55
	var cargo_z := rear_z - cargo_len * 0.5 - 0.1
	_add_box(body, Vector3(W, H - ride - 0.9, cargo_len), Vector3(0, ride + 0.62 + (H - ride - 0.9) * 0.5, cargo_z), _cargo_material(), true)
	for i in 5:
		var rz: float = cargo_z - cargo_len * 0.5 + cargo_len * float(i) / 4.0
		_add_box(body, Vector3(W + 0.02, H - ride - 0.95, 0.07), Vector3(0, ride + 0.62 + (H - ride - 0.9) * 0.5, rz), _trim_material(), false)
	# Bumper, plate, lights.
	_add_box(body, Vector3(W * 0.96, 0.34, 0.2), Vector3(0, ride + 0.3, front_z + 0.05), _trim_material(), false)
	_add_box(body, Vector3(W * 0.9, 0.26, 0.16), Vector3(0, ride + 0.35, rear_z - 0.05), _trim_material(), false)
	_add_box(body, Vector3(0.42, 0.14, 0.03), Vector3(0, ride + 0.55, rear_z + 0.04), _plate_material(), false)
	for sx in [-0.72, 0.72]:
		_add_box(body, Vector3(0.36, 0.17, 0.07), Vector3(sx, ride + 0.72, front_z - 0.01), headlight_material(), false)
		lights.append(_add_box(body, Vector3(0.24, 0.22, 0.07), Vector3(sx + 0.08, ride + 0.74, rear_z + 0.02), taillight_material(false), false))
	var z_front := front_z + 0.95
	var z_rear := rear_z - 1.25
	result["wheel_radius"] = r
	_add_wheel_pair(root, result, W * 0.44, z_front, z_rear, r, 0.32)
	for wx in [-W * 0.42, W * 0.42]:
		var extra := _add_wheel(root, Vector3(wx, r, z_rear - 1.05), r, 0.32)
		result["wheels"].append(extra)
	result["half_width"] = W * 0.5
	result["half_length"] = L * 0.5
	result["height"] = H
	result["mass"] = float(spec["mass"])
	result["wheelbase"] = absf(z_rear - z_front)
	result["front_axle_z"] = z_front
	result["rear_axle_z"] = z_rear


static func _build_bus(root: Node3D, body: Node3D, spec: Dictionary, result: Dictionary) -> void:
	var paint: Array = result["body_meshes"]
	var lights: Array = result["brake_lights"]
	var L := float(spec["length"])
	var W := float(spec["width"])
	var H := float(spec["height"])
	var r := float(spec["wheel_radius"])
	var ride := float(spec["ride"])
	var front_z := -L * 0.5
	var rear_z := L * 0.5
	paint.append(_add_box(body, Vector3(W, H - ride - 0.1, L), Vector3(0, ride + 0.1 + (H - ride - 0.1) * 0.5, 0), null))
	_add_box(body, Vector3(W * 0.97, 0.42, L * 0.96), Vector3(0, ride + 0.28, 0), _trim_material(), false)
	# Rooftop air-conditioning pod.
	_add_box(body, Vector3(W * 0.7, 0.16, L * 0.25), Vector3(0, H + 0.06, 0.3), _cargo_material(), false)
	# Long side windows.
	for sx in [-1.0, 1.0]:
		_add_box(body, Vector3(0.05, 0.95, L * 0.86), Vector3(sx * (W * 0.5 + 0.004), ride + 1.72, 0.1), _glass_material(), false)
	_add_box(body, Vector3(W * 0.86, 1.15, 0.06), Vector3(0, ride + 1.62, front_z - 0.005), _glass_material(), false)
	_add_box(body, Vector3(W * 0.8, 0.55, 0.05), Vector3(0, ride + 2.35, rear_z + 0.005), _glass_material(), false)
	# Doors outlines and destination board.
	for i in 4:
		var dz: float = front_z + L * (0.2 + 0.18 * float(i))
		_add_box(body, Vector3(W + 0.02, 1.9, 0.06), Vector3(0, ride + 1.45, dz), _trim_material(), false)
	_add_box(body, Vector3(W * 0.5, 0.2, 0.04), Vector3(0, ride + 2.95, front_z - 0.02), _trim_material(), false)
	_add_box(body, Vector3(W * 0.9, 0.26, 0.16), Vector3(0, ride + 0.4, front_z - 0.03), _trim_material(), false)
	_add_box(body, Vector3(W * 0.9, 0.26, 0.16), Vector3(0, ride + 0.4, rear_z + 0.03), _trim_material(), false)
	_add_box(body, Vector3(0.44, 0.14, 0.03), Vector3(0, ride + 0.62, rear_z + 0.06), _plate_material(), false)
	for sx in [-0.78, 0.78]:
		_add_box(body, Vector3(0.36, 0.2, 0.07), Vector3(sx, ride + 0.82, front_z - 0.01), headlight_material(), false)
		lights.append(_add_box(body, Vector3(0.22, 0.3, 0.07), Vector3(sx + 0.08, ride + 0.92, rear_z + 0.06), taillight_material(false), false))
	var z_front := front_z + 1.55
	var z_rear := rear_z - 1.7
	result["wheel_radius"] = r
	_add_wheel_pair(root, result, W * 0.45, z_front, z_rear, r, 0.34)
	result["half_width"] = W * 0.5
	result["half_length"] = L * 0.5
	result["height"] = H
	result["mass"] = float(spec["mass"])
	result["wheelbase"] = absf(z_rear - z_front)
	result["front_axle_z"] = z_front
	result["rear_axle_z"] = z_rear
