# Traffic Racer 3D

An endless 3D highway racer for Godot 4 (GDScript), in the style of Traffic Racer.

- Third-person chase camera behind and above the car. The car stays near the
  bottom-centre of the screen while the road and traffic stretch out ahead.
- The highway looks endless, but it is built from a small pool of road segments
  that are recycled as the player drives forward. No large map is created.
- Smooth acceleration and braking, lateral steering, traffic cars with lane
  changes, collision detection, distance and performance scoring, and growing
  difficulty.
- Touch controls for Android phones (steer left / right, GAS, BRAKE) plus
  keyboard controls for desktop testing.

## Run

Open the folder in Godot 4.7 (or newer 4.x) and press **Play**. The main scene
is `res://scenes/main.tscn`.

Keyboard: `W` / `Up` = gas, `S` / `Down` = brake, `A` / `Left` and `D` / `Right` = steer.

## How the recycled road works

`scripts/road_manager.gd` creates `GameConfig.SEGMENT_POOL_SIZE` (8) road
segments once. Together they cover a window of 320 m around the player
(about 270+ m ahead, at least 12 m behind, so the road always stays under the
chase camera).

Each frame `update_player()` checks the back segment. When its back edge is
`SEGMENT_RECYCLE_BEHIND` (52 m) behind the player, the segment is moved (not
recreated) to the front of the window and its scenery is re-rolled. The road
is seamless because every segment is 40 m long, markings repeat every 8 m and
all segments share the same meshes and materials.

Environment objects (trees, buildings, lamp posts) are MultiMesh instances
owned by each segment. They move and re-roll with their segment, so old
scenery disappears with its segment and nothing is allocated per recycle.

Traffic uses `GameConfig.TRAFFIC_POOL_SIZE` (16) pooled cars. Inactive cars
are hidden and reused for new spawns.

## Project layout

```
project.godot            project settings, input actions, mobile renderer
export_presets.cfg       Android export preset (arm64)
scenes/
  main.tscn              world, sun, road manager, traffic manager, player, camera, HUD
  road_segment.tscn      one reusable road piece (geometry built in script)
  player_car.tscn        player car
  traffic_car.tscn       pooled traffic car
  hud.tscn               HUD and touch controls (built in script)
scripts/
  game_config.gd         all tuning values (lanes, speeds, pool sizes, scoring)
  road_assets.gd         shared meshes, materials and textures for road and scenery
  car_visuals.gd         shared low-poly car builder (sedan, hatchback, van, truck)
  road_manager.gd        road segment pool, recycling, coverage
  road_segment.gd        road piece geometry and scenery pools
  player_car.gd          driving physics, steering, wheels
  traffic_car.gd         one traffic car
  traffic_manager.gd     traffic pool, spawning, lane changes, collisions, overtakes
  chase_camera.gd        Traffic Racer style chase camera
  hud.gd                 score, speed, popups, menu, game over, touch controls
  main.gd                game states: menu, playing, game over
assets/icons/            steering chevron icons
```

All visuals are built from code with shared primitive meshes, so the project
has no external art dependencies.

## Scoring

- 1 point per metre, rising a little with difficulty.
- Overtake: +25. Near miss (passing very close): +100.
- Difficulty grows with distance: more traffic, faster traffic, higher top speed.
- Best score is saved to `user://traffic_racer.cfg`.

## Android

The project is set to landscape, the Mobile renderer, and stretch mode
`canvas_items` with a 1280x720 base, so the HUD and touch buttons scale to any
phone screen. To export, install the Android export templates and the Android
SDK, then use **Project > Export > Android** (or `godot --headless --export-debug Android build/traffic_racer_3d.apk`).
