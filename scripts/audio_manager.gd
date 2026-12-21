class_name AudioManager
extends Node
## Procedural audio for the game. Every sound is synthesised once at startup
## into a small looping AudioStreamWAV, so the project needs no audio files.
##
## - Engine loop: pitch and volume follow RPM and throttle.
## - Tire screech loop: volume follows tire slip.
## - Crash, button click and bonus sounds: short one-shots.
## - Background music: an 8 s synth loop.
## Music and SFX volumes are controlled separately from the settings menu.

const MUSIC_RATE := 11025
const SFX_RATE := 22050

var music_volume := 0.7
var sfx_volume := 0.8

var _engine: AudioStreamPlayer
var _tire: AudioStreamPlayer
var _music: AudioStreamPlayer
var _crash_player: AudioStreamPlayer
var _click_player: AudioStreamPlayer
var _bonus_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _horn_on := false
var _crash_stream: AudioStreamWAV
var _click_stream: AudioStreamWAV
var _bonus_stream: AudioStreamWAV
var _engine_active := false
var _silent_driver := false


func _ready() -> void:
	# Headless test runs use a Dummy audio driver. Streams are still generated
	# (so logic can be tested) but playback is not started because the dummy
	# driver never drains playing streams.
	_silent_driver = AudioServer.get_driver_name() == "Dummy"
	_engine = _make_player("Engine")
	_tire = _make_player("Tire")
	_music = _make_player("Music")
	_crash_player = _make_player("Crash")
	_click_player = _make_player("Click")
	_bonus_player = _make_player("Bonus")
	_horn_player = _make_player("Horn")

	_engine.stream = _make_engine_loop()
	_tire.stream = _make_tire_loop()
	_music.stream = _make_music_loop()
	_crash_stream = _make_crash()
	_click_stream = _make_click()
	_bonus_stream = _make_bonus()
	_crash_player.stream = _crash_stream
	_click_player.stream = _click_stream
	_bonus_player.stream = _bonus_stream
	_horn_player.stream = _make_horn_loop()

	_engine.volume_db = -80.0
	_tire.volume_db = -80.0
	_music.volume_db = linear_to_db(maxf(music_volume, 0.0001)) - 6.0
	_crash_player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) - 2.0
	_click_player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) - 8.0
	_bonus_player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) - 5.0
	_horn_player.volume_db = -80.0
	if not _silent_driver:
		_engine.play()
		_tire.play()
		_music.play()
		_horn_player.play()


func _exit_tree() -> void:
	# Stop every stream and free the players before the tree shuts down so no
	# playback objects stay alive at exit.
	for p in [_engine, _tire, _music, _crash_player, _click_player, _bonus_player, _horn_player]:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	_engine = null
	_tire = null
	_music = null
	_crash_player = null
	_click_player = null
	_bonus_player = null
	_horn_player = null
	_crash_stream = null
	_click_stream = null
	_bonus_stream = null


func _make_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	add_child(p)
	return p


func set_volumes(music: float, sfx: float) -> void:
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	_music.volume_db = linear_to_db(maxf(music_volume, 0.0001)) - 6.0
	_crash_player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) - 2.0
	_click_player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) - 8.0
	_bonus_player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) - 5.0


## Updates the engine sound from the car's RPM, throttle and whether the run is active.
func update_engine(rpm: float, throttle: float, active: bool) -> void:
	if not active:
		_engine_active = false
		_engine.volume_db = -80.0
		return
	_engine_active = true
	var pitch := clampf(0.62 + (rpm - 900.0) / 5500.0 * 1.75, 0.55, 2.6)
	_engine.pitch_scale = pitch
	var gain := 0.30 + 0.32 * clampf(throttle, 0.0, 1.0) + 0.12 * clampf(rpm / 6400.0, 0.0, 1.0)
	var db := linear_to_db(maxf(gain * sfx_volume, 0.0001)) - 4.0
	_engine.volume_db = db


## Updates tire screech from slip amount (0..1).
func update_tire(slip: float, active: bool) -> void:
	if not active or slip < 0.25:
		_tire.volume_db = -80.0
		return
	var gain := clampf((slip - 0.25) / 0.75, 0.0, 1.0) * 0.55
	_tire.volume_db = linear_to_db(maxf(gain * sfx_volume, 0.0001)) - 3.0
	_tire.pitch_scale = 0.9 + slip * 0.35


func play_crash(strength: float) -> void:
	if _silent_driver:
		return
	_crash_player.volume_db = linear_to_db(clampf(0.5 + strength / 30.0, 0.4, 1.0) * maxf(sfx_volume, 0.0001)) - 2.0
	_crash_player.pitch_scale = clampf(0.9 + strength / 60.0, 0.85, 1.3)
	_crash_player.play()


func play_click() -> void:
	if _silent_driver:
		return
	_click_player.play()


func play_bonus() -> void:
	if _silent_driver:
		return
	_bonus_player.play()


## Turns the horn loop on or off while the HUD horn switch is held.
func update_horn(active: bool) -> void:
	if active == _horn_on:
		return
	_horn_on = active
	if _silent_driver:
		return
	if active:
		_horn_player.volume_db = linear_to_db(maxf(0.55 * sfx_volume, 0.0001)) - 4.0
		_horn_player.pitch_scale = 1.0
		if not _horn_player.playing:
			_horn_player.play()
	else:
		_horn_player.volume_db = -80.0


# --- Stream synthesis ----------------------------------------------------

func _wav(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		# The WAV mixer in Godot 4.7 reads one frame past loop_end
		# (godotengine/godot#124849). Using the frame count crashes the audio
		# thread as soon as the loop wraps; the last valid frame index is safe.
		wav.loop_end = maxi(samples.size() - 1, 1)
	return wav


func _make_engine_loop() -> AudioStreamWAV:
	# 0.5 s loop: 30 exact cycles of 60 Hz, rich harmonics for a combustion tone.
	var rate := 16000
	var n := rate / 2
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / float(rate)
		var v := sin(TAU * 30.0 * t) * 0.12
		for h in range(1, 7):
			v += sin(TAU * 60.0 * t * float(h) + float(h) * 0.3) / float(h) * 0.14
		# Subtle pulse modulation.
		v *= 0.85 + 0.15 * sin(TAU * 15.0 * t)
		s[i] = v * 0.75
	return _wav(s, rate, true)


func _make_tire_loop() -> AudioStreamWAV:
	var rate := 16000
	var n := rate / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.55 + noise * 0.45
		var squeal := sin(TAU * 880.0 * t) * 0.25 + sin(TAU * 1320.0 * t) * 0.15
		var am := 0.6 + 0.4 * sin(TAU * 38.0 * t)
		s[i] = (lp * 0.55 + squeal * 0.4) * am
	return _wav(s, rate, true)


func _make_click() -> AudioStreamWAV:
	var rate := SFX_RATE
	var n := int(rate * 0.07)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / float(rate)
		var env := exp(-t * 60.0)
		s[i] = (sin(TAU * 1500.0 * t) * 0.6 + sin(TAU * 900.0 * t) * 0.3) * env
	return _wav(s, rate, false)


func _make_bonus() -> AudioStreamWAV:
	var rate := SFX_RATE
	var n := int(rate * 0.24)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / float(rate)
		var freq := 780.0 if t < 0.09 else 1180.0
		var env := exp(-fmod(t, 0.09) * 26.0) if t < 0.2 else 0.0
		s[i] = sin(TAU * freq * t) * env * 0.6
	return _wav(s, rate, false)


func _make_horn_loop() -> AudioStreamWAV:
	# Two-tone classic car horn loop: 0.4 s, 400 Hz + 500 Hz with soft edges.
	var rate := 16000
	var n := int(rate * 0.4)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / float(rate)
		var a := sin(TAU * 400.0 * t) + 0.65 * sin(TAU * 1200.0 * t) + 0.25 * sin(TAU * 2000.0 * t)
		var b := sin(TAU * 500.0 * t) + 0.6 * sin(TAU * 1500.0 * t) + 0.2 * sin(TAU * 2500.0 * t)
		var v := tanh((a + b * 0.85) * 1.3) * 0.42
		var fade := minf(1.0, minf(t / 0.012, (0.4 - t) / 0.012))
		s[i] = v * clampf(fade, 0.0, 1.0)
	return _wav(s, rate, true)


func _make_crash() -> AudioStreamWAV:
	var rate := SFX_RATE
	var n := int(rate * 0.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var env := exp(-t * 7.5)
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.35 + noise * 0.65
		var thump := sin(TAU * (95.0 - 80.0 * t) * t) * exp(-t * 12.0)
		var metal := sin(TAU * 420.0 * t) * 0.2 + sin(TAU * 690.0 * t) * 0.12
		s[i] = (lp * 0.75 * env + thump * 0.9 + metal * env)
	return _wav(s, rate, false)


func _make_music_loop() -> AudioStreamWAV:
	# 8 s loop at 120 BPM: Am - F - C - G progression with bass, pad,
	# arpeggio melody, kick and hi-hat. Synthesised once at startup.
	var rate := MUSIC_RATE
	var seconds := 8.0
	var n := int(rate * seconds)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var beat_len := seconds / 16.0  # 16 beats = 4 bars
	var bass_notes: Array[float] = [110.0, 87.31, 130.81, 98.0]
	var chords: Array = [
		[220.0, 261.63, 329.63],   # Am
		[174.61, 220.0, 261.63],   # F
		[261.63, 329.63, 392.0],   # C
		[196.0, 246.94, 293.66],   # G
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	for i in n:
		var t := float(i) / float(rate)
		var beat := t / beat_len
		var beat_i := int(beat)
		var beat_frac := beat - float(beat_i)
		var bar := (beat_i / 4) % 4
		var step := beat_i % 4
		var v := 0.0
		# Bass (eighth-note pulse).
		var bass_f := bass_notes[bar]
		var eighth_frac := fmod(t, beat_len * 0.5) / (beat_len * 0.5)
		var bass_env := exp(-eighth_frac * 4.0)
		v += (sin(TAU * bass_f * t) * 0.7 + sin(TAU * bass_f * 2.0 * t) * 0.25) * bass_env * 0.32
		# Pad chord.
		var chord: Array = chords[bar]
		for f in chord:
			v += sin(TAU * float(f) * t) * 0.06
		# Arpeggio lead (eighth notes, chord tones one octave up).
		var arp_index := beat_i % 3
		var arp_f: float = float(chord[arp_index]) * 2.0
		var arp_t := fmod(t, beat_len * 0.5)
		v += sin(TAU * arp_f * t) * exp(-arp_t * 9.0) * 0.2
		# Kick drum on each beat.
		if step == 0 or step == 2:
			var kt := beat_frac * beat_len
			v += sin(TAU * (130.0 - 200.0 * kt) * kt) * exp(-kt * 18.0) * 0.55
		# Snare-ish noise on beats 2 and 4.
		if step == 1 or step == 3:
			var st_t := beat_frac * beat_len
			v += rng.randf_range(-1.0, 1.0) * exp(-st_t * 42.0) * 0.12
		# Hi-hat on every half beat.
		var hh_t := fmod(t, beat_len * 0.5)
		v += rng.randf_range(-1.0, 1.0) * exp(-hh_t * 90.0) * 0.06
		samples[i] = v
	return _wav(samples, rate, true)
