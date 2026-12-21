class_name RoadSegment
extends Node3D
## One reusable piece of highway.
##
## The static road geometry is built once from shared resources. Every
## decoration (trees, bushes, rocks, buildings, lamp posts) lives in MultiMesh
## pools owned by this segment, so re-rolling the scenery never creates or
## frees nodes and the scenery moves away with its segment.

const TREE_COUNT := 16
const BUSH_COUNT := 10
const ROCK_COUNT := 6
const BUILDING_COUNT := 7
const LAMP_COUNT := 4
const POST_COUNT := 8
const RAIL_X := GameConfig.ROAD_HALF_WIDTH + 1.75

const BUILDING_TINTS: Array[Color] = [
	Color(0.92, 0.9, 0.86),
	Color(0.93, 0.82, 0.68),
	Color(0.78, 0.74, 0.72),
	Color(0.7, 0.8, 0.92),
	Color(0.9, 0.78, 0.66),
	Color(0.8, 0.88, 0.82),
	Color(0.88, 0.72, 0.7),
]

var _canopy_mm: MultiMeshInstance3D
var _trunk_mm: MultiMeshInstance3D
var _bush_mm: MultiMeshInstance3D
var _rock_mm: MultiMeshInstance3D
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
		var shoulder_x: float = side * (GameConfig.ROAD_HALF_WIDTH + 1.65)
		_add_static(RoadAssets.shoulder_mesh(), RoadAssets.shoulder_material(), Vector3(shoulder_x, -0.14, 0.0), false)
		_add_static(RoadAssets.rail_mesh(), RoadAssets.rail_material(), Vector3(side * RAIL_X, 0.74, 0.0), true)
		_add_posts(side)
	var markings := MeshInstance3D.new()
	markings.name = "Markings"
	markings.mesh = RoadAssets.marking_mesh()
	markings.material_override = RoadAssets.marking_material()
	markings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(markings)
	var rumbles := MeshInstance3D.new()
	rumbles.name = "RumbleStrips"
	rumbles.mesh = RoadAssets.rumble_mesh()
	rumbles.material_override = RoadAssets.shoulder_material()
	rumbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rumbles)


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
	var refs := MultiMesh.new()
	refs.transform_format = MultiMesh.TRANSFORM_3D
	refs.mesh = RoadAssets.reflector_mesh()
	refs.instance_count = POST_COUNT
	var spacing := GameConfig.SEGMENT_LENGTH / float(POST_COUNT)
	for i in POST_COUNT:
		var z := -GameConfig.SEGMENT_LENGTH * 0.5 + spacing * (float(i) + 0.5)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(side * RAIL_X, 0.42, z)))
		# Amber reflector on top of every rail post faces the traffic.
		refs.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(side * (RAIL_X - 0.07), 0.82, z)))
	var mmi := _make_mmi("RailPosts", mm, RoadAssets.post_material(), true)
	add_child(mmi)
	var ref_mmi := _make_mmi("RailReflectors", refs, RoadAssets.reflector_material(), false)
	add_child(ref_mmi)


# --- Decoration pools ---------------------------------------------------

func _make_mmi(node_name: String, mm: MultiMesh, mat: Material, cast_shadow: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Decorations move when the segment is recycled, so use a fixed wide bounds box.
	mmi.custom_aabb = AABB(
		Vector3(-210.0, -2.0, -GameConfig.SEGMENT_LENGTH * 0.5 - 8.0),
		Vector3(420.0, 110.0, GameConfig.SEGMENT_LENGTH + 16.0))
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
	_bush_mm = _new_mmi("Bushes", RoadAssets.bush_mesh(), RoadAssets.canopy_material(), BUSH_COUNT, true, false)
	_rock_mm = _new_mmi("Rocks", RoadAssets.rock_mesh(), RoadAssets.rock_material(), ROCK_COUNT, true, false)
	_building_mm = _new_mmi("Buildings", RoadAssets.building_mesh(), RoadAssets.building_material(), BUILDING_COUNT, true, true)
	# Lamp posts stay at fixed spots so they form a steady rhythm along the road.
	var poles := _new_mmi("LampPoles", RoadAssets.pole_mesh(), RoadAssets.lamp_material(), LAMP_COUNT, false, true)
	var heads := _new_mmi("LampHeads", RoadAssets.lamp_mesh(), RoadAssets.lamp_glow_material(), LAMP_COUNT, false, false)
	var lamp_z := [-10.0, 10.0]
	var index := 0
	for z in lamp_z:
		for side in [-1.0, 1.0]:
			var x: float = side * (GameConfig.ROAD_HALF_WIDTH + 2.15)
			poles.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, 3.25, z)))
			var arm_dir: float = -side
			heads.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x + arm_dir * 0.55, 6.48, z)))
			index += 1


static func _hidden_transform() -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))


## Makes all decorations invisible without freeing anything.
func set_decor_hidden() -> void:
	var hidden := _hidden_transform()
	for mmi: MultiMeshInstance3D in [_trunk_mm, _canopy_mm, _bush_mm, _rock_mm, _building_mm]:
		var mm: MultiMesh = mmi.multimesh
		for i in mm.instance_count:
			mm.set_instance_transform(i, hidden)


## Re-rolls the scenery. Called every time the segment is moved to the front
## of the road: the old decorations are dropped and new ones are placed.
func reroll_decor() -> void:
	var half_len := GameConfig.SEGMENT_LENGTH * 0.5
	# --- Trees on both sides ---
	for i in TREE_COUNT:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * _rng.randf_range(13.5, 48.0)
		var z := _rng.randf_range(-half_len + 1.0, half_len - 1.0)
		var s := _rng.randf_range(0.85, 1.75)
		var trunk_y := 0.8 * s - 0.05
		var canopy_y := trunk_y + 0.7 * s + 0.9 * s
		var rot := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		_trunk_mm.multimesh.set_instance_transform(i, Transform3D(rot.scaled(Vector3(s, s, s)), Vector3(x, trunk_y, z)))
		_canopy_mm.multimesh.set_instance_transform(i, Transform3D(rot.scaled(Vector3(s, s * _rng.randf_range(0.9, 1.25), s)), Vector3(x, canopy_y, z)))
		var green := Color(_rng.randf_range(0.16, 0.32), _rng.randf_range(0.42, 0.62), _rng.randf_range(0.15, 0.26))
		_canopy_mm.multimesh.set_instance_color(i, green)
	# --- Bushes close to the shoulder ---
	for i in BUSH_COUNT:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * _rng.randf_range(GameConfig.ROAD_HALF_WIDTH + 3.2, 18.0)
		var z := _rng.randf_range(-half_len + 0.5, half_len - 0.5)
		var s := _rng.randf_range(0.7, 1.5)
		var pos := Vector3(x, 0.32 * s, z)
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * 0.8, s))
		_bush_mm.multimesh.set_instance_transform(i, Transform3D(basis, pos))
		_bush_mm.multimesh.set_instance_color(i, Color(_rng.randf_range(0.2, 0.34), _rng.randf_range(0.45, 0.62), _rng.randf_range(0.18, 0.28)))
	# --- Rocks ---
	for i in ROCK_COUNT:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * _rng.randf_range(GameConfig.ROAD_HALF_WIDTH + 3.5, 36.0)
		var z := _rng.randf_range(-half_len + 1.0, half_len - 1.0)
		var s := _rng.randf_range(0.5, 1.6)
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * _rng.randf_range(0.6, 1.0), s * _rng.randf_range(0.8, 1.3)))
		_rock_mm.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(x, 0.15 * s, z)))
		var g := _rng.randf_range(0.42, 0.58)
		_rock_mm.multimesh.set_instance_color(i, Color(g, g * 0.97, g * 0.9))
	# --- Buildings (open land on some segments) ---
	var hidden := _hidden_transform()
	var building_count := 0
	if _rng.randf() < 0.82:
		building_count = _rng.randi_range(3, BUILDING_COUNT)
	for i in BUILDING_COUNT:
		if i >= building_count:
			_building_mm.multimesh.set_instance_transform(i, hidden)
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var width := _rng.randf_range(9.0, 18.0)
		var depth := _rng.randf_range(9.0, 18.0)
		var height := _rng.randf_range(8.0, 36.0)
		var z := lerpf(-half_len + 6.0, half_len - 6.0, _rng.randf())
		var x := side * _rng.randf_range(27.0 + depth * 0.5, 62.0 + depth * 0.5)
		var basis := Basis.IDENTITY.scaled(Vector3(width, height, depth))
		_building_mm.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(x, height * 0.5 - 0.06, z)))
		_building_mm.multimesh.set_instance_color(i, BUILDING_TINTS[_rng.randi() % BUILDING_TINTS.size()])
