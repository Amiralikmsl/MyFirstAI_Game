# Traffic Racer 3D

An endless 3D highway racer for Godot 4 (GDScript), in the style of Traffic Racer,
with Iranian cars, realistic handling, physical collisions, a garage with upgrades
and a bright daytime look.

## Run

Open the folder in Godot 4.7 (or newer 4.x) and press **Play**. The main scene is
`res://scenes/main.tscn`.

Keyboard: `W` / `Up` = gas, `S` / `Down` = brake, `A` / `Left` and `D` / `Right` = steer.

## Features

### Driving physics (`scripts/player_car.gd`)

- Bicycle-model handling with front and rear slip angles, weight transfer and
  tire grip. Understeer, controlled tire slip, lateral scrub and stability assist
  keep normal highway driving stable.
- Progressive, speed-sensitive steering: sharp at low speed, calm at high speed,
  with smooth input ramping, speed-sensitive steering angle and natural return
  to centre / straightening after release.
- Engine with a torque curve, a 5-speed automatic gearbox, RPM, engine braking,
  aerodynamic drag and rolling resistance. Acceleration is progressive and
  different for every car.
- Grip-limited braking with front weight transfer (nose dive), rear squat on
  acceleration, body roll in corners and a small spring-damper heave over road
  bumps. Wheels spin, steer and follow the road.
- Touch controls (GAS, BRAKE, steer left / right) use smoothed inputs and can be
  tuned with a steering sensitivity slider.

### Physical collisions (`scripts/collision.gd`, `scripts/traffic_manager.gd`)

- Continuous (swept) oriented-box collision detection on the XZ plane using the
  separating axis theorem, so cars cannot pass through each other at any speed
  or frame rate.
- Front, rear and side contacts are all detected. Impacts exchange momentum using
  impulse resolution with restitution and friction weighted by vehicle mass, add
  yaw spin for off-centre hits and push the boxes apart so cars never stay stuck
  inside each other.
- Collisions slow the cars, trigger a crash sound, spark and dust particles, a
  short flash light and camera shake, then end the run. Collision layers and
  masks are defined in `GameConfig`.

### Iranian cars (`scripts/car_database.gd`, `scripts/car_visuals.gd`)

- Peugeot 206, Saipa Pride, Saipa Quick, Saipa Tiba, Peugeot 405, IKCO Samand,
  Peugeot Pars, Renault Tondar 90 and IKCO Dena.
- Each car is built procedurally from its own lofted body sections: its own
  length, width, height, wheelbase, ride height, hood, cabin, hatch or trunk,
  roof line, wheel size, glass, mirrors, bumpers, grille, headlights, taillights,
  plate and paint palette. Iranian cars appear in traffic and can be bought,
  painted, upgraded and selected in the garage.
- Utility traffic also includes a cargo van, a cargo truck and a city bus.
- Every car has its own acceleration, top speed, braking, grip, mass and steering.

### Graphics and lighting

- Bright daytime sky, ACES tonemapping with raised exposure, strong warm sun with
  shadows, sky ambient light, gentle fog, subtle glow and sky reflections.
- Asphalt, grass, gravel and building textures are generated procedurally at
  startup. Multi-beam guardrails, posts, lane markings, rumble strips, dirt
  shoulders, trees, bushes, rocks, lamp posts and buildings line the highway.
- Distant blue mountains and green side hills follow the player in Z.
- Cars use clearcoat paint, reflective glass, alloy wheels with spokes, emissive
  headlights, brake lights that brighten under braking, working spot headlights
  on the player car, tire smoke under hard braking, collision particles, speed
  streaks and a speed-widened camera with subtle cornering lean.

### Road pooling and environment (`scripts/road_manager.gd`, `scripts/road_segment.gd`)

- 8 road segments are created once. When the back segment is 52 m behind the
  player it is moved (not recreated) to the front and its scenery is re-rolled.
  The road stays seamless, 268 m ahead and 12 m behind the camera.
- Scenery lives in MultiMesh pools owned by each segment, so it moves and
  disappears with its segment. Nothing is allocated per recycle.

### Traffic AI (`scripts/traffic_manager.gd`, `scripts/traffic_car.gd`)

- 16 pooled vehicles with mixed Iranian cars, vans, trucks and buses.
- Cars keep safe following distances, brake smoothly, accelerate at their own
  rate, change lanes only when there is room (never into the player), avoid
  spawning near the player and are hard-separated so they never overlap.
- Difficulty grows with distance: more traffic, faster cars, faster spawns.

### UI, garage, upgrades and economy (`scripts/hud.gd`, `scripts/save_data.gd`)

- In-run HUD: score, distance, coins, best score, custom analogue speedometer
  with digital km/h, RPM bar and gear, bonus popups, pause button and touch
  controls.
- Main menu, garage (3D car preview, car switching, buy / select, paint swatches,
  stat bars, four upgrade lines), settings (music, SFX and steering sensitivity
  sliders), pause menu (resume, restart, main menu) and game over screen
  (score, distance, coins earned, best, retry, garage, menu).
- Coins are earned from the run score and saved. Car purchases, paint, upgrades
  (engine, brakes, tires, handling, 5 levels each), the selected car, best score
  and settings persist in `user://traffic_racer.cfg`.

### Audio (`scripts/audio_manager.gd`)

- All sounds are synthesised at startup into small PCM streams: RPM/load-driven
  engine loop, tire screech on slip, crash impact, UI click, bonus chime and an
  8 second looping synth music track. Music and SFX volumes are separate.

### Android

- Landscape, Mobile renderer, `canvas_items` stretch with 1280x720 base, 60 fps
  cap, pooled nodes, MultiMesh scenery, no per-frame allocations, 2-split
  directional shadows without vehicle shadows inside the road pool, and light
  particle counts. Use **Project > Export > Android** (preset already included).

## Project layout

```
project.godot            project settings, input actions, mobile renderer
export_presets.cfg       Android export preset (arm64)
scenes/
  main.tscn              world, sun, backdrop, road, traffic, player, camera, effects, audio, HUD
  road_segment.tscn      one reusable road piece (geometry built in script)
  player_car.tscn        player car
  traffic_car.tscn       pooled traffic car
  hud.tscn               HUD, menus and touch controls (built in script)
scripts/
  game_config.gd         tuning values, collision layers, economy
  car_database.gd        Iranian car specs, prices, colours, upgrades, traffic mix
  save_data.gd           persistent profile (best, coins, cars, paint, upgrades, settings)
  collision.gd           swept OBB SAT + impulse solver
  car_visuals.gd         procedural Iranian car and utility vehicle builder
  road_assets.gd         shared meshes, materials and textures
  road_manager.gd        road segment pool and recycling
  road_segment.gd        road piece geometry and MultiMesh scenery
  backdrop.gd            mountains and side hills
  player_car.gd          driving physics, engine, suspension, wheels, lights, smoke
  traffic_car.gd         one traffic vehicle
  traffic_manager.gd     traffic pool, AI, following, lane changes, collisions
  chase_camera.gd        Traffic Racer style chase camera
  effects.gd             pooled crash particles and flash
  audio_manager.gd       procedural engine, tire, crash, UI and music audio
  speedometer.gd         custom-drawn speedometer
  hud.gd                 HUD, menus, garage, settings, pause, touch controls
  main.gd                states: menu, playing, paused, game over; lighting setup
assets/icons/            steering chevron icons
```

## Scoring

- 1 point per metre, rising with difficulty.
- Overtake: +25. Near miss: +100.
- Coins: score x 0.125.
- Difficulty grows with distance: more traffic, faster traffic, higher top speed.
- Profile is saved to `user://traffic_racer.cfg`.
