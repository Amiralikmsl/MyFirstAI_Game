class_name RoadAssets
extends RefCounted
## Shared meshes, materials and procedural textures for the highway and
## roadside scenery. Every resource is created once and reused by every road
## segment, so recycling a segment never allocates new geometry.

static var _cache: Dictionary = {}


# --- Materials ----------------------------------------------------------

static func asphalt_material() -> StandardMaterial3D:
	if _cache.has("asphalt_mat"):
		return _cache["asphalt_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.40, 0.42, 0.46)
	m.albedo_texture = _asphalt_texture()
	m.roughness = 0.86
	m.metallic = 0.05
	m.metallic_specular = 0.35
	_cache["asphalt_mat"] = m
	return m


static func grass_material() -> StandardMaterial3D:
	if _cache.has("grass_mat"):
		return _cache["grass_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.38, 0.62, 0.27)
	m.albedo_texture = _noise_texture(0.72, 1.0, 64)
	m.uv1_scale = Vector3(48.0, 6.0, 1.0)
	m.roughness = 1.0
	_cache["grass_mat"] = m
	return m


static func shoulder_material() -> StandardMaterial3D:
	if _cache.has("shoulder_mat"):
		return _cache["shoulder_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.64, 0.57, 0.45)
	m.albedo_texture = _noise_texture(0.72, 1.0, 64)
	m.uv1_scale = Vector3(2.0, 12.0, 1.0)
	m.roughness = 0.96
	_cache["shoulder_mat"] = m
	return m


static func marking_material() -> StandardMaterial3D:
	if _cache.has("marking_mat"):
		return _cache["marking_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.96, 0.92)
	m.emission_enabled = true
	m.emission = Color(0.9, 0.9, 0.86)
	m.emission_energy_multiplier = 0.12
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache["marking_mat"] = m
	return m


static func rail_material() -> StandardMaterial3D:
	if _cache.has("rail_mat"):
		return _cache["rail_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 0.83, 0.87)
	m.metallic = 0.82
	m.roughness = 0.28
	_cache["rail_mat"] = m
	return m


static func post_material() -> StandardMaterial3D:
	if _cache.has("post_mat"):
		return _cache["post_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.52, 0.55, 0.6)
	m.metallic = 0.55
	m.roughness = 0.45
	_cache["post_mat"] = m
	return m


static func reflector_material() -> StandardMaterial3D:
	if _cache.has("reflector_mat"):
		return _cache["reflector_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.62, 0.12)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.55, 0.1)
	m.emission_energy_multiplier = 1.6
	m.roughness = 0.25
	_cache["reflector_mat"] = m
	return m


static func canopy_material() -> StandardMaterial3D:
	if _cache.has("canopy_mat"):
		return _cache["canopy_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	_cache["canopy_mat"] = m
	return m


static func trunk_material() -> StandardMaterial3D:
	if _cache.has("trunk_mat"):
		return _cache["trunk_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.3, 0.19)
	m.roughness = 1.0
	_cache["trunk_mat"] = m
	return m


static func building_material() -> StandardMaterial3D:
	if _cache.has("building_mat"):
		return _cache["building_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0)
	m.albedo_texture = _window_texture()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	m.metallic = 0.08
	_cache["building_mat"] = m
	return m


static func lamp_material() -> StandardMaterial3D:
	if _cache.has("lamp_mat"):
		return _cache["lamp_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.63, 0.67)
	m.metallic = 0.65
	m.roughness = 0.4
	_cache["lamp_mat"] = m
	return m


static func lamp_glow_material() -> StandardMaterial3D:
	if _cache.has("lamp_glow_mat"):
		return _cache["lamp_glow_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.98, 0.96, 0.88)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.93, 0.76)
	m.emission_energy_multiplier = 0.9
	m.roughness = 0.3
	_cache["lamp_glow_mat"] = m
	return m


static func rock_material() -> StandardMaterial3D:
	if _cache.has("rock_mat"):
		return _cache["rock_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0)
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	_cache["rock_mat"] = m
	return m


static func backdrop_material() -> StandardMaterial3D:
	if _cache.has("backdrop_mat"):
		return _cache["backdrop_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0)
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache["backdrop_mat"] = m
	return m


# --- Meshes -------------------------------------------------------------

static func _mesh(key: String, builder: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = builder.call()
	return _cache[key]


static func road_mesh() -> Mesh:
	return _mesh("road_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(GameConfig.ROAD_WIDTH, 0.3, GameConfig.SEGMENT_LENGTH)
		return m)


static func ground_mesh() -> Mesh:
	return _mesh("ground_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(420.0, 0.2, GameConfig.SEGMENT_LENGTH)
		return m)


static func shoulder_mesh() -> Mesh:
	return _mesh("shoulder_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(3.4, 0.26, GameConfig.SEGMENT_LENGTH)
		return m)


static func rail_mesh() -> Mesh:
	return _mesh("rail_mesh", func() -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var beam_top := BoxMesh.new()
		beam_top.size = Vector3(0.07, 0.15, GameConfig.SEGMENT_LENGTH)
		var beam_bottom := BoxMesh.new()
		beam_bottom.size = Vector3(0.07, 0.15, GameConfig.SEGMENT_LENGTH)
		var web := BoxMesh.new()
		web.size = Vector3(0.05, 0.10, GameConfig.SEGMENT_LENGTH)
		st.append_from(beam_top, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.11, 0.0)))
		st.append_from(beam_bottom, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.11, 0.0)))
		st.append_from(web, 0, Transform3D(Basis.IDENTITY, Vector3(0.015, 0.0, 0.0)))
		return st.commit())


static func post_mesh() -> Mesh:
	return _mesh("post_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(0.11, 0.92, 0.11)
		return m)


static func reflector_mesh() -> Mesh:
	return _mesh("reflector_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(0.06, 0.14, 0.045)
		return m)


static func tree_canopy_mesh() -> Mesh:
	return _mesh("canopy_mesh", func() -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 1.9
		sphere.radial_segments = 8
		sphere.rings = 4
		st.append_from(sphere, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.05, 1.0)), Vector3.ZERO))
		st.append_from(sphere, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(0.72, 0.72, 0.72)), Vector3(0.5, 0.42, 0.16)))
		st.append_from(sphere, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(0.68, 0.7, 0.68)), Vector3(-0.44, 0.36, -0.2)))
		return st.commit())


static func tree_trunk_mesh() -> Mesh:
	return _mesh("trunk_mesh", func() -> CylinderMesh:
		var m := CylinderMesh.new()
		m.top_radius = 0.13
		m.bottom_radius = 0.23
		m.height = 1.6
		m.radial_segments = 6
		m.rings = 1
		return m)


static func bush_mesh() -> Mesh:
	return _mesh("bush_mesh", func() -> SphereMesh:
		var m := SphereMesh.new()
		m.radius = 0.55
		m.height = 0.85
		m.radial_segments = 6
		m.rings = 3
		return m)


static func rock_mesh() -> Mesh:
	return _mesh("rock_mesh", func() -> SphereMesh:
		var m := SphereMesh.new()
		m.radius = 0.6
		m.height = 0.7
		m.radial_segments = 5
		m.rings = 2
		return m)


static func building_mesh() -> Mesh:
	return _mesh("building_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(1.0, 1.0, 1.0)
		return m)


static func pole_mesh() -> Mesh:
	return _mesh("pole_mesh", func() -> CylinderMesh:
		var m := CylinderMesh.new()
		m.top_radius = 0.07
		m.bottom_radius = 0.13
		m.height = 6.6
		m.radial_segments = 6
		m.rings = 1
		return m)


static func lamp_mesh() -> Mesh:
	return _mesh("lamp_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(1.15, 0.13, 0.32)
		return m)


## Lane markings for one segment: two solid edge lines and dashed lane dividers.
## The dash pattern (3.2 m painted, 4.8 m gap) fits a whole number of times in
## the 40 m segment, so markings line up across segment borders.
static func marking_mesh() -> Mesh:
	if _cache.has("marking_mesh"):
		return _cache["marking_mesh"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.012
	var half_len := GameConfig.SEGMENT_LENGTH * 0.5
	for side in [-1.0, 1.0]:
		var edge_x: float = side * (GameConfig.ROAD_HALF_WIDTH - 0.32)
		_quad(st, edge_x - 0.10, edge_x + 0.10, -half_len, half_len, y)
	var cycle := 8.0
	var dash_len := 3.2
	for lane in range(1, GameConfig.LANE_COUNT):
		var line_x := -GameConfig.ROAD_HALF_WIDTH + float(lane) * GameConfig.LANE_WIDTH
		var z := -half_len
		while z < half_len - 0.01:
			_quad(st, line_x - 0.075, line_x + 0.075, z, z + dash_len, y)
			z += cycle
	var mesh := st.commit()
	_cache["marking_mesh"] = mesh
	return mesh


## Dark rumble strips outside the shoulder, one each side.
static func rumble_mesh() -> Mesh:
	if _cache.has("rumble_mesh"):
		return _cache["rumble_mesh"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_len := GameConfig.SEGMENT_LENGTH * 0.5
	for side in [-1.0, 1.0]:
		for i in 40:
			var z := -half_len + float(i) * 1.0
			var x: float = side * (GameConfig.ROAD_HALF_WIDTH + 1.0)
			_quad(st, x - 0.35, x + 0.35, z, z + 0.55, -0.115)
	var mesh := st.commit()
	_cache["rumble_mesh"] = mesh
	return mesh


static func _quad(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	var a := Vector3(x0, y, z0)
	var b := Vector3(x1, y, z0)
	var c := Vector3(x1, y, z1)
	var d := Vector3(x0, y, z1)
	for v in [a, b, c, a, c, d]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


# --- Procedural textures ------------------------------------------------

static func _noise_texture(low: float, high: float, size: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 1337
	noise.frequency = 0.06
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var v := lerpf(low, high, clampf(n, 0.0, 1.0))
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Detailed asphalt: aggregate speckles, faint streaks and tar patches.
static func _asphalt_texture() -> ImageTexture:
	var size := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var noise := FastNoiseLite.new()
	noise.seed = 99
	noise.frequency = 0.09
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var base := 0.78 + 0.14 * noise.get_noise_2d(float(x) * 1.3, float(y) * 0.5)
			# Darker wheel-wear tracks and lighter polished lane centres.
			var band := 0.90 + 0.10 * cos(float(x) / float(size) * TAU * 2.0)
			var streak := 0.04 * sin(float(y) * 0.9 + float(x) * 0.2)
			var v := base * band + streak
			# Fine aggregate grain, brighter stones and dark pores.
			var r := rng.randf()
			if r < 0.05:
				v += 0.18
			elif r < 0.11:
				v -= 0.14
			v += rng.randf_range(-0.035, 0.035)
			v = clampf(v, 0.38, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _window_texture() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var wall := Color(0.86, 0.86, 0.86)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in size:
		for x in size:
			var cx := x % 8
			var cy := y % 8
			var is_frame := (cx == 1 or cx == 6 or cy == 1 or cy == 6)
			var is_window := cx >= 2 and cx <= 5 and cy >= 2 and cy <= 5
			if is_window:
				var lit := rng.randf()
				var pane := Color(0.3, 0.45, 0.66).lerp(Color(0.62, 0.78, 0.92), lit * 0.6)
				img.set_pixel(x, y, pane)
			elif is_frame:
				img.set_pixel(x, y, Color(0.66, 0.68, 0.72))
			else:
				img.set_pixel(x, y, wall)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
