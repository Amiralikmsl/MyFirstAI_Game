class_name RoadManager
extends Node3D
## Object pool for the highway.
##
## A fixed number of road segments exists. The segments together cover a
## window of the highway around the player. When the player drives past the
## back segment, that segment is moved (not recreated) to the front of the
## window and its scenery is re-rolled. The highway therefore looks endless
## while only a handful of segments stay alive in memory.

@export var segment_scene: PackedScene

var _segments: Array[RoadSegment] = []
var _front_z := 0.0
var _player_z := 0.0
var _recycle_count := 0
signal segment_recycled


func _ready() -> void:
	for i in GameConfig.SEGMENT_POOL_SIZE:
		var segment: RoadSegment = segment_scene.instantiate()
		segment.name = "RoadSegment%02d" % i
		add_child(segment)
		_segments.append(segment)
	reset_around(0.0)


## Places the whole pool around the given player Z position.
func reset_around(player_z: float) -> void:
	var ahead := GameConfig.SEGMENT_POOL_SIZE - GameConfig.SEGMENTS_BEHIND_START
	_front_z = player_z - GameConfig.SEGMENT_LENGTH * float(ahead)
	for i in _segments.size():
		var segment := _segments[i]
		segment.position.z = _front_z + GameConfig.SEGMENT_LENGTH * (float(i) + 0.5)
		segment.reroll_decor()
	_player_z = player_z


## Call every frame with the player's Z position. Recycles every segment that
## has left the window behind the player.
func update_player(player_z: float) -> void:
	_player_z = player_z
	var half_len := GameConfig.SEGMENT_LENGTH * 0.5
	while _segments.size() > 0:
		var back: RoadSegment = _segments[_segments.size() - 1]
		if back.position.z + half_len <= _player_z + GameConfig.SEGMENT_RECYCLE_BEHIND:
			break
		# Recycle: take the old back segment and put it in front of the rest.
		_segments.pop_back()
		_front_z -= GameConfig.SEGMENT_LENGTH
		back.position.z = _front_z + half_len
		back.reroll_decor()
		_segments.push_front(back)
		_recycle_count += 1
		segment_recycled.emit()


## Z position of the front edge of the furthest road segment.
func get_front_z() -> float:
	return _front_z


func get_segment_count() -> int:
	return _segments.size()


func get_recycle_count() -> int:
	return _recycle_count


## World Z of the back edge of the road window (for debugging and tests).
func get_back_z() -> float:
	return _front_z + GameConfig.SEGMENT_LENGTH * float(_segments.size())
