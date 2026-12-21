class_name GameConfig
extends RefCounted
## Shared tuning values for the endless highway racer.
## The highway runs along the Z axis. Forward is -Z.

# --- Road ---------------------------------------------------------------
const LANE_COUNT := 4
const LANE_WIDTH := 3.6
const ROAD_WIDTH := 14.4
const ROAD_HALF_WIDTH := 7.2
const SEGMENT_LENGTH := 40.0
const SEGMENT_POOL_SIZE := 8
const SEGMENTS_BEHIND_START := 2
## A segment goes back into the pool when its back edge is this far behind the player.
## The chase camera sits about 9 m behind the car, so the road always stays under it.
const SEGMENT_RECYCLE_BEHIND := 52.0

# --- Player -------------------------------------------------------------
const PLAYER_START_SPEED := 18.0
const PLAYER_BASE_MAX_SPEED := 60.0
const PLAYER_MAX_SPEED_GAIN := 10.0
const PLAYER_ACCEL := 8.5
const PLAYER_COAST_DECEL := 3.5
const PLAYER_BRAKE_DECEL := 24.0
const PLAYER_CRASH_DECEL := 45.0
const PLAYER_MAX_LATERAL_SPEED := 11.0
const PLAYER_LATERAL_ACCEL := 48.0
const PLAYER_MAX_X := ROAD_HALF_WIDTH - 1.15
const PLAYER_HALF_WIDTH := 0.86
const PLAYER_HALF_LENGTH := 2.0
const PLAYER_MAX_YAW := 0.2
const PLAYER_MAX_ROLL := 0.05

# --- Collision layers ---------------------------------------------------
## Bit values used by the physics shapes of the vehicles.
const LAYER_PLAYER := 1
const LAYER_TRAFFIC := 2
const LAYER_WORLD := 4
const MASK_PLAYER := LAYER_TRAFFIC | LAYER_WORLD
const MASK_TRAFFIC := LAYER_PLAYER | LAYER_TRAFFIC | LAYER_WORLD

# --- Traffic ------------------------------------------------------------
const TRAFFIC_POOL_SIZE := 16
const TRAFFIC_MIN_COUNT := 7
const TRAFFIC_MAX_COUNT := 16
const TRAFFIC_SPAWN_INTERVAL_START := 1.15
const TRAFFIC_SPAWN_INTERVAL_END := 0.4
const TRAFFIC_SPAWN_AHEAD := 22.0
const TRAFFIC_SPAWN_GAP := 26.0
const TRAFFIC_DESPAWN_BEHIND := 26.0
const TRAFFIC_LANE_CHANGE_GAP := 22.0
const TRAFFIC_MIN_SPEED := 9.0
const TRAFFIC_MAX_SPEED := 26.0
const TRAFFIC_SPEED_AT_MAX_DIFFICULTY := 34.0
const TRAFFIC_MIN_PLAYER_SPAWN_DISTANCE := 45.0

# --- Score and difficulty ------------------------------------------------
const DIFFICULTY_DISTANCE := 4500.0
const SCORE_OVERTAKE := 25
const SCORE_NEAR_MISS := 100
const NEAR_MISS_GAP := 1.7
const COINS_PER_SCORE := 0.125
const SAVE_PATH := "user://traffic_racer.cfg"

## World X position of a lane centre (lane 0 is the left-most lane).
static func lane_x(lane: int) -> float:
	return (float(lane) - float(LANE_COUNT - 1) * 0.5) * LANE_WIDTH
