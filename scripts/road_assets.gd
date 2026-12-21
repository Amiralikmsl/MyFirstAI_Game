class_name RoadAssets
extends RefCounted
## Shared meshes and materials for the road pieces and roadside props.
## Every resource is created once and reused by every road segment, so
## recycling a segment never allocates new geometry.

static var _cache: Dictionary = {}

# --- Materials ----------------------------------------------------------

static func asphalt_material() -> StandardMaterial3D:
	if _cache.has("asphalt_mat"):
		return _cache["asphalt_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.21, 0.24)
	m.albedo_texture = _noise_texture(0.55, 0.95, 64)
	m.uv1_scale = Vector3(3.0, 8.0, 1.0)
	m.roughness = 0.92
	_cache["asphalt_mat"] = m
	return m


static func grass_material() -> StandardMaterial3D:
	if _cache.has("grass_mat"):
		return _cache["grass_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.33, 0.52, 0.24)
	m.albedo_texture = _noise_texture(0.6, 1.0, 64)
	m.uv1_scale = Vector3(40.0, 5.0, 1.0)
	m.roughness = 1.0
	_cache["grass_mat"] = m
	return m


static func shoulder_material() -> StandardMaterial3D:
	if _cache.has("shoulder_mat"):
		return _cache["shoulder_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.5, 0.52)
	m.roughness = 0.95
	_cache["shoulder_mat"] = m
	return m


static func marking_material() -> StandardMaterial3D:
	if _cache.has("marking_mat"):
		return _cache["marking_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.93, 0.88)
	m.roughness = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache["marking_mat"] = m
	return m


static func rail_material() -> StandardMaterial3D:
	if _cache.has("rail_mat"):
		return _cache["rail_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.74, 0.78)
	m.metallic = 0.6
	m.roughness = 0.4
	_cache["rail_mat"] = m
	return m


static func post_material() -> StandardMaterial3D:
	if _cache.has("post_mat"):
		return _cache["post_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.44, 0.47)
	m.metallic = 0.4
	m.roughness = 0.55
	_cache["post_mat"] = m
	return m


static func canopy_material() -> StandardMaterial3D:
	if _cache.has("canopy_mat"):
		return _cache["canopy_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0)
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	_cache["canopy_mat"] = m
	return m


static func trunk_material() -> StandardMaterial3D:
	if _cache.has("trunk_mat"):
		return _cache["trunk_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.25, 0.16)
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
	m.roughness = 0.85
	_cache["building_mat"] = m
	return m


static func lamp_material() -> StandardMaterial3D:
	if _cache.has("lamp_mat"):
		return _cache["lamp_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.57, 0.6)
	m.metallic = 0.5
	m.roughness = 0.5
	_cache["lamp_mat"] = m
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
		m.size = Vector3(360.0, 0.2, GameConfig.SEGMENT_LENGTH)
		return m)


static func shoulder_mesh() -> Mesh:
	return _mesh("shoulder_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(2.6, 0.24, GameConfig.SEGMENT_LENGTH)
		return m)


static func rail_mesh() -> Mesh:
	return _mesh("rail_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(0.09, 0.32, GameConfig.SEGMENT_LENGTH)
		return m)


static func post_mesh() -> Mesh:
	return _mesh("post_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(0.1, 0.85, 0.1)
		return m)


static func tree_canopy_mesh() -> Mesh:
	return _mesh("canopy_mesh", func() -> SphereMesh:
		var m := SphereMesh.new()
		m.radius = 1.1
		m.height = 2.3
		m.radial_segments = 7
		m.rings = 4
		return m)


static func tree_trunk_mesh() -> Mesh:
	return _mesh("trunk_mesh", func() -> CylinderMesh:
		var m := CylinderMesh.new()
		m.top_radius = 0.14
		m.bottom_radius = 0.22
		m.height = 1.4
		m.radial_segments = 6
		m.rings = 1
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
		m.bottom_radius = 0.11
		m.height = 6.5
		m.radial_segments = 6
		m.rings = 1
		return m)


static func lamp_mesh() -> Mesh:
	return _mesh("lamp_mesh", func() -> BoxMesh:
		var m := BoxMesh.new()
		m.size = Vector3(1.0, 0.12, 0.28)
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
		var edge_x: float = side * (GameConfig.ROAD_HALF_WIDTH - 0.3)
		_quad(st, edge_x - 0.09, edge_x + 0.09, -half_len, half_len, y)
	var cycle := 8.0
	var dash_len := 3.2
	for lane in range(1, GameConfig.LANE_COUNT):
		var line_x := -GameConfig.ROAD_HALF_WIDTH + float(lane) * GameConfig.LANE_WIDTH
		var z := -half_len
		while z < half_len - 0.01:
			_quad(st, line_x - 0.07, line_x + 0.07, z, z + dash_len, y)
			z += cycle
	var mesh := st.commit()
	_cache["marking_mesh"] = mesh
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


static func _window_texture() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var wall := Color(0.86, 0.86, 0.86)
	var pane := Color(0.16, 0.22, 0.34)
	for y in size:
		for x in size:
			var cx := x % 8
			var cy := y % 8
			var is_window := cx >= 2 and cx <= 5 and cy >= 2 and cy <= 5
			img.set_pixel(x, y, pane if is_window else wall)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
