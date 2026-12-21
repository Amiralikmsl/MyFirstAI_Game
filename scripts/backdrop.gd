class_name Backdrop
extends Node3D
## Distant scenery that always stays ahead of the player: a blue mountain
## range on the horizon and green hills on both sides of the highway.
## Built once as two low-poly meshes and only moved in Z, so it costs
## almost nothing on mobile.

var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	var material: StandardMaterial3D = _make_material()
	_add_layer("SideHills", _build_side_hills(), material)
	_add_layer("FarMountains", _build_far_mountains(), material)


func _make_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	return m


func _add_layer(node_name: String, mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 400.0
	add_child(mi)
	_meshes.append(mi)


func _noise(i: int, seed_val: int, freq: float) -> float:
	var x := float(i) * freq + float(seed_val) * 0.37
	return (sin(x * 1.7) + sin(x * 3.1 + 1.2) * 0.5 + sin(x * 5.3 + 2.4) * 0.25) / 1.75


## Curtain of ridges across the horizon (facing the player, far ahead).
func _build_far_mountains() -> ArrayMesh:
	var steps := 44
	var x0 := -520.0
	var x1 := 520.0
	var z_base := -430.0
	var top_col := Color(0.76, 0.84, 0.95)
	var base_col := Color(0.52, 0.65, 0.84)
	return _build_strip(steps, x0, x1, z_base, 46.0, 40.0, 16.0, 11, base_col, top_col)


func _build_strip(steps: int, x0: float, x1: float, z_base: float, base_h: float, amp: float, bump: float,
		seed_val: int, base_col: Color, top_col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_base := Vector3.ZERO
	var prev_peak := Vector3.ZERO
	var has_prev := false
	for i in steps + 1:
		var t := float(i) / float(steps)
		var x := lerpf(x0, x1, t)
		var h := base_h + amp * _noise(i, seed_val, 0.42) + bump * sin(t * PI)
		var z := z_base + 32.0 * _noise(i, seed_val + 3, 0.66)
		var peak := Vector3(x, maxf(6.0, h), z)
		var base := Vector3(x, -4.0, z)
		if has_prev:
			# Two triangles for the strip between the previous column and this one.
			_emit_tri(st, prev_base, base_col, base, base_col, peak, top_col)
			_emit_tri(st, prev_base, base_col, peak, top_col, prev_peak, top_col)
		prev_base = base
		prev_peak = peak
		has_prev = true
	return st.commit()


func _emit_tri(st: SurfaceTool, a: Vector3, ca: Color, b: Vector3, cb: Color, c: Vector3, cc: Color) -> void:
	st.set_color(ca)
	st.set_normal(Vector3(0, 0.3, -1).normalized())
	st.add_vertex(a)
	st.set_color(cb)
	st.set_normal(Vector3(0, 0.3, -1).normalized())
	st.add_vertex(b)
	st.set_color(cc)
	st.set_normal(Vector3(0, 0.3, -1).normalized())
	st.add_vertex(c)


## Hills running along both sides of the road (ridge walls facing the road).
func _build_side_hills() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 26
	var z0 := -360.0
	var z1 := 50.0
	var top_col := Color(0.46, 0.62, 0.48)
	var base_col := Color(0.36, 0.5, 0.4)
	for side in [-1.0, 1.0]:
		var prev_base := Vector3.ZERO
		var prev_peak := Vector3.ZERO
		var has_prev := false
		for i in steps + 1:
			var t := float(i) / float(steps)
			var z := lerpf(z0, z1, t)
			var x: float = side * (120.0 + 55.0 * (0.5 + 0.5 * _noise(i, 21 if side > 0 else 31, 0.55)))
			var h := 34.0 + 30.0 * _noise(i, 41 if side > 0 else 51, 0.5)
			var peak := Vector3(x, maxf(8.0, h), z)
			var base := Vector3(x - side * 40.0, -4.0, z)
			if has_prev:
				if side > 0.0:
					_emit_tri(st, prev_base, base_col, prev_peak, top_col, base, base_col)
					_emit_tri(st, base, base_col, prev_peak, top_col, peak, top_col)
				else:
					_emit_tri(st, prev_base, base_col, base, base_col, peak, top_col)
					_emit_tri(st, prev_base, base_col, peak, top_col, prev_peak, top_col)
			prev_base = base
			prev_peak = peak
			has_prev = true
	return st.commit()


## Keeps the backdrop centred ahead of the player (only Z changes).
func follow(player_z: float) -> void:
	position.z = player_z
