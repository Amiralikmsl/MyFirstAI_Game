class_name RoadSegment
extends Node3D
## One reusable piece of highway.
##
## The static road geometry is built once from shared resources. Every
## decoration (trees, buildings, lamp posts) lives in MultiMesh pools owned by
## this segment, so re-rolling the scenery never creates or frees nodes.

const TREE_COUNT := 14
const BUILDING_COUNT := 6
const LAMP_COUNT := 4
const POST_COUNT := 8
const RAIL_X := GameConfig.ROAD_HALF_WIDTH + 1.3

const BUILDING_TINTS: Array[Color] = [
	Color(0.8, 0.8, 0.82),
	Color(0.84, 0.77, 0.66),
	Color(0.68, 0.64, 0.62),
	Color(0.62, 0.7, 0.8),
	Color(0.82, 0.72, 0.62),
	Color(0.72, 0.78, 0.74),
]

var _canopy_mm: MultiMeshInstance3D
var _trunk_mm: MultiMeshInstance3D
var _building_mm: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_build_static_parts()
	_build_decor_pools()
	set_decor_hidden()


# --- Static geometry ----------------------------------------------------

func _build_static_parts() -> void:
	_add_static(RoadAssets.road_mesh(), RoadAssets.asphalt_material(), Vector3(0.0, -0.15, 0.0), true)
	_add_static(RoadAssets.ground_mesh(), RoadAssets.grass_material(), Vector3(0.0, -0.16, 0.0), false)
	for side in [-1.0, 1.0]:
		var shoulder_x: float = side * (GameConfig.ROAD_HALF_WIDTH + 1.3)
		_add_static(RoadAssets.shoulder_mesh(), RoadAssets.shoulder_material(), Vector3(shoulder_x, -0.13, 0.0), false)
		_add_static(RoadAssets.rail_mesh(), RoadAssets.rail_material(), Vector3(side * RAIL_X, 0.72, 0.0), true)
		_add_posts(side)
	var markings := MeshInstance3D.new()
	markings.name = "Markings"
	markings.mesh = RoadAssets.marking_mesh()
	markings.material_override = RoadAssets.marking_material()
	markings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(markings)


func _add_static(mesh: Mesh, mat: Material, pos: Vector3, cast_shadow: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_posts(side: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RoadAssets.post_mesh()
	mm.instance_count = POST_COUNT
	var spacing := GameConfig.SEGMENT_LENGTH / float(POST_COUNT)
	for i in POST_COUNT:
		var z := -GameConfig.SEGMENT_LENGTH * 0.5 + spacing * (float(i) + 0.5)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(side * RAIL_X, 0.36, z)))
	var mmi := _make_mmi("RailPosts", mm, RoadAssets.post_material(), true)
	add_child(mmi)


# --- Decoration pools ---------------------------------------------------

func _make_mmi(node_name: String, mm: MultiMesh, mat: Material, cast_shadow: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Decorations move when the segment is recycled, so use a fixed wide bounds box.
	mmi.custom_aabb = AABB(
		Vector3(-190.0, -2.0, -GameConfig.SEGMENT_LENGTH * 0.5 - 8.0),
		Vector3(380.0, 80.0, GameConfig.SEGMENT_LENGTH + 16.0))
	return mmi


func _new_mmi(node_name: String, mesh: Mesh, mat: Material, count: int, colored: bool, cast_shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colored
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := _make_mmi(node_name, mm, mat, cast_shadow)
	add_child(mmi)
	return mmi


func _build_decor_pools() -> void:
	_trunk_mm = _new_mmi("TreeTrunks", RoadAssets.tree_trunk_mesh(), RoadAssets.trunk_material(), TREE_COUNT, false, true)
	_canopy_mm = _new_mmi("TreeCanopies", RoadAssets.tree_canopy_mesh(), RoadAssets.canopy_material(), TREE_COUNT, true, true)
	_building_mm = _new_mmi("Buildings", RoadAssets.building_mesh(), RoadAssets.building_material(), BUILDING_COUNT, true, true)
	# Lamp posts stay at fixed spots so they form a steady rhythm along the road.
	var poles := _new_mmi("LampPoles", RoadAssets.pole_mesh(), RoadAssets.lamp_material(), LAMP_COUNT, false, true)
	var heads := _new_mmi("LampHeads", RoadAssets.lamp_mesh(), RoadAssets.lamp_material(), LAMP_COUNT, false, false)
	var lamp_z := [-10.0, 10.0]
	var index := 0
	for z in lamp_z:
		for side in [-1.0, 1.0]:
			var x: float = side * (GameConfig.ROAD_HALF_WIDTH + 2.0)
			poles.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, 3.22, z)))
			var arm_dir: float = -side
			heads.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x + arm_dir * 0.5, 6.42, z)))
			index += 1


static func _hidden_transform() -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))


## Makes all decorations invisible without freeing anything.
func set_decor_hidden() -> void:
	var hidden := _hidden_transform()
	for mmi: MultiMeshInstance3D in [_trunk_mm, _canopy_mm, _building_mm]:
		var mm: MultiMesh = mmi.multimesh
		for i in mm.instance_count:
			mm.set_instance_transform(i, hidden)


## Re-rolls the scenery. Called every time the segment is moved to the front
## of the road: the old decorations are dropped and new ones are placed.
func reroll_decor() -> void:
	var half_len := GameConfig.SEGMENT_LENGTH * 0.5
	# --- Trees (both sides, always present) ---
	for i in TREE_COUNT:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * _rng.randf_range(11.5, 42.0)
		var z := _rng.randf_range(-half_len + 1.0, half_len - 1.0)
		var s := _rng.randf_range(0.8, 1.55)
		var trunk_y := 0.7 * s - 0.05
		var canopy_y := trunk_y + 0.7 * s + 0.95 * s
		var rot := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		_trunk_mm.multimesh.set_instance_transform(i, Transform3D(rot.scaled(Vector3(s, s, s)), Vector3(x, trunk_y, z)))
		_canopy_mm.multimesh.set_instance_transform(i, Transform3D(rot.scaled(Vector3(s, s * _rng.randf_range(0.9, 1.2), s)), Vector3(x, canopy_y, z)))
		var green := Color(_rng.randf_range(0.16, 0.3), _rng.randf_range(0.38, 0.56), _rng.randf_range(0.15, 0.24))
		_canopy_mm.multimesh.set_instance_color(i, green)
	# --- Buildings (sometimes the road passes through open land) ---
	var hidden := _hidden_transform()
	var building_count := 0
	if _rng.randf() < 0.78:
		building_count = _rng.randi_range(3, BUILDING_COUNT)
	for i in BUILDING_COUNT:
		if i >= building_count:
			_building_mm.multimesh.set_instance_transform(i, hidden)
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var width := _rng.randf_range(9.0, 17.0)
		var depth := _rng.randf_range(9.0, 17.0)
		var height := _rng.randf_range(9.0, 34.0)
		var z := lerpf(-half_len + 6.0, half_len - 6.0, _rng.randf())
		var x := side * _rng.randf_range(19.0 + depth * 0.5, 52.0 + depth * 0.5)
		var basis := Basis.IDENTITY.scaled(Vector3(width, height, depth))
		_building_mm.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(x, height * 0.5 - 0.06, z)))
		_building_mm.multimesh.set_instance_color(i, BUILDING_TINTS[_rng.randi() % BUILDING_TINTS.size()])
