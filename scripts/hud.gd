class_name GameHud
extends CanvasLayer
## All on-screen UI: game HUD with speedometer, touch controls, main menu,
## garage (car selection, purchase, paint, upgrades with a live 3D preview),
## settings, pause menu and game over screen. Built in code with anchors so
## it scales to every landscape phone screen.

signal start_pressed
signal retry_pressed
signal menu_pressed
signal garage_pressed
signal settings_pressed
signal pause_pressed
signal resume_pressed
signal restart_pressed
signal garage_changed(car_id: String, color: Color)
signal garage_closed
signal settings_changed
signal settings_closed
signal camera_pressed
signal headlights_toggled(on: bool)
signal ui_click

# Input state read by the game controller every frame.
var steer_axis := 0.0
var gas_held := false
var brake_held := false
var handbrake_held := false
var horn_held := false
var headlights_on := true
var save: SaveData

var _left_held := false
var _right_held := false

var _root: Control
var _score_label: Label
var _best_label: Label
var _bonus_label: Label
var _speedometer: Speedometer
var _speed_lines: SpeedLinesControl
var _controls_root: Control
var _pause_button: ClassicButton
var _menu_root: Control
var _menu_best_label: Label
var _menu_coins_label: Label
var _over_root: Control
var _over_title: Label
var _over_score: Label
var _over_distance: Label
var _over_best: Label
var _new_best_label: Label
var _pause_root: Control
var _garage_root: Control
var _settings_root: Control
var _bold_font: Font
var _bonus_tween: Tween

# Garage widgets
var _garage_index := 0
var _preview_container: SubViewportContainer
var _preview_vp: SubViewport
var _preview_car: Node3D
var _garage_name: Label
var _garage_desc: Label
var _garage_price: Label
var _garage_wallet: Label
var _garage_msg: Label
var _garage_action: Button
var _swatch_box: HBoxContainer
var _upgrade_box: VBoxContainer
var _spec_bars: Dictionary = {}
var _spec_values: Dictionary = {}
var _paint_buttons: Array[Button] = []
var _upgrade_buttons: Dictionary = {}
var _upgrade_labels: Dictionary = {}

# Settings widgets
var _music_slider: HSlider
var _sfx_slider: HSlider
var _sens_slider: HSlider
var _music_value: Label
var _sfx_value: Label
var _sens_value: Label


class ScorePanel extends Control:
	## Classic brushed-metal score / record plate with a small gold trophy.
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_style_box(ClassicButton.make_box(Color(0, 0, 0, 0), 18, Color(0, 0, 0, 0), 0, true), Rect2(1.0, 1.0, w - 2.0, h - 2.0))
		draw_style_box(ClassicButton.make_box(Color(0.10, 0.11, 0.12), 16, Color(0.03, 0.03, 0.04), 1), Rect2(0.0, 0.0, w, h))
		draw_style_box(ClassicButton.make_box(Color(0.74, 0.77, 0.80), 14, Color(0.96, 0.97, 0.98), 1), Rect2(2.0, 2.0, w - 4.0, h - 4.0))
		draw_style_box(ClassicButton.make_box(Color(0.02, 0.02, 0.03), 12, Color(0.30, 0.32, 0.34), 1), Rect2(5.0, 5.0, w - 10.0, h - 10.0))
		draw_style_box(ClassicButton.make_box(Color(0.075, 0.08, 0.09), 10, Color(1, 1, 1, 0.07), 1), Rect2(8.0, 8.0, w - 16.0, h - 16.0))
		draw_line(Vector2(14.0, 10.5), Vector2(w - 14.0, 10.5), Color(1, 1, 1, 0.12), 1.0, true)
		draw_line(Vector2(16.0, h - 11.0), Vector2(w - 16.0, h - 11.0), Color(0.80, 0.13, 0.14, 0.75), 1.6, true)
		_draw_trophy(Vector2(42.0, h * 0.5 - 1.0), 21.0)

	func _draw_trophy(c: Vector2, s: float) -> void:
		var gold := Color(0.96, 0.74, 0.24)
		var hi := Color(1.0, 0.90, 0.55)
		var dark := Color(0.50, 0.34, 0.08)
		# Handles.
		draw_arc(c + Vector2(-s * 0.60, -s * 0.42), s * 0.34, PI * 0.5, PI * 1.5, 10, gold, 2.8, true)
		draw_arc(c + Vector2(s * 0.60, -s * 0.42), s * 0.34, -PI * 0.5, PI * 0.5, 10, gold, 2.8, true)
		# Cup.
		var pts := PackedVector2Array([
			c + Vector2(-s * 0.62, -s * 0.92),
			c + Vector2(s * 0.62, -s * 0.92),
			c + Vector2(s * 0.48, -s * 0.34),
			c + Vector2(s * 0.16, s * 0.10),
			c + Vector2(-s * 0.16, s * 0.10),
			c + Vector2(-s * 0.48, -s * 0.34),
		])
		draw_colored_polygon(pts, gold)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-s * 0.48, -s * 0.84),
			c + Vector2(-s * 0.18, -s * 0.84),
			c + Vector2(-s * 0.22, -s * 0.02),
			c + Vector2(-s * 0.40, -s * 0.32),
		]), hi)
		draw_line(c + Vector2(-s * 0.66, -s * 0.92), c + Vector2(s * 0.66, -s * 0.92), hi, 2.8, true)
		# Stem and base.
		draw_rect(Rect2(c.x - s * 0.13, c.y + s * 0.10, s * 0.26, s * 0.40), gold)
		draw_style_box(ClassicButton.make_box(dark, 2, Color(0, 0, 0, 0), 0), Rect2(c.x - s * 0.40, c.y + s * 0.50, s * 0.80, s * 0.12))
		draw_style_box(ClassicButton.make_box(gold, 2, Color(0, 0, 0, 0), 0), Rect2(c.x - s * 0.52, c.y + s * 0.62, s * 1.04, s * 0.24))
		draw_line(c + Vector2(-s * 0.46, c.y * 0.0 + s * 0.67), c + Vector2(s * 0.46, s * 0.67), hi, 1.6, true)


class SpeedLinesControl extends Control:
	## Subtle radial speed streaks at high speed.
	var intensity := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_intensity(value: float) -> void:
		var v := clampf(value, 0.0, 1.0)
		if absf(v - intensity) > 0.02:
			intensity = v
			queue_redraw()

	func _draw() -> void:
		if intensity <= 0.02:
			return
		var center := size * 0.5
		var max_r := center.length()
		for i in 14:
			var ang := TAU * float(i) / 14.0 + 0.22 * sin(float(i) * 2.7)
			var dir := Vector2(cos(ang), sin(ang))
			var inner := center + dir * max_r * (0.62 + 0.08 * sin(float(i) * 1.9))
			var outer := center + dir * max_r * 0.98
			draw_line(inner, outer, Color(1, 1, 1, 0.16 * intensity), 2.0, true)


func _ready() -> void:
	_bold_font = _make_bold_font()
	_build_ui()
	show_menu(false)
	show_game_over(false)
	show_pause(false)
	show_garage(false)
	show_settings(false)
	set_playing(false)


func _process(delta: float) -> void:
	if _preview_car != null and _garage_root != null and _garage_root.visible:
		_preview_car.rotation.y += delta * 0.45


# --- Public API ---------------------------------------------------------

func bind_save(p_save: SaveData) -> void:
	save = p_save
	_set_wallet(save.coins)
	_refresh_settings_ui()
	_garage_index = _index_of(save.selected)


func set_runtime(score: float, _distance: float, speed_mps: float, best: int, _coins := -1, _rpm_ratio := 0.0, _gear := 1) -> void:
	_score_label.text = "%d" % int(score)
	best = maxi(best, 0)
	_best_label.text = "RECORD  %d" % best
	if _menu_best_label != null:
		_menu_best_label.text = "BEST  %d" % best
	_speedometer.set_speed(speed_mps * 3.6)
	_speed_lines.set_intensity(clampf((speed_mps - 38.0) / 32.0, 0.0, 1.0))


func set_playing(playing: bool) -> void:
	_controls_root.visible = playing
	if not playing:
		_release_all()


func show_menu(show: bool) -> void:
	_menu_root.visible = show
	if show:
		_refresh_wallet()


func show_pause(show: bool) -> void:
	_pause_root.visible = show
	if show:
		set_playing(false)


func pause_visible() -> bool:
	return _pause_root.visible


func show_settings(show: bool) -> void:
	_settings_root.visible = show
	if show:
		_refresh_settings_ui()


func show_garage(show: bool) -> void:
	_garage_root.visible = show
	if show:
		if save != null:
			_garage_index = _index_of(save.selected)
		_refresh_garage()


func garage_visible() -> bool:
	return _garage_root.visible


func game_over_visible() -> bool:
	return _over_root.visible


func show_game_over(show: bool, score := 0.0, distance := 0.0, best := 0, new_best := false, _coins_earned := 0) -> void:
	_over_root.visible = show
	if not show:
		return
	_over_score.text = "%d" % int(score)
	_over_distance.text = "DISTANCE   %d m" % int(distance)
	_over_best.text = "BEST RECORD   %d" % best
	_new_best_label.visible = new_best
	_over_title.text = "NEW BEST!" if new_best else "CRASHED!"
	_over_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if new_best else Color(1.0, 0.42, 0.36))
	_refresh_wallet()


func show_bonus(points: int, near_miss: bool) -> void:
	_bonus_label.text = ("NEAR MISS   +%d" if near_miss else "OVERTAKE   +%d") % points
	_bonus_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3) if near_miss else Color(0.92, 0.97, 1.0))
	_bonus_label.modulate.a = 1.0
	_bonus_label.position.y = 0.0
	if _bonus_tween != null and _bonus_tween.is_valid():
		_bonus_tween.kill()
	_bonus_tween = create_tween().set_parallel(true)
	_bonus_tween.tween_property(_bonus_label, "modulate:a", 0.0, 0.9).set_delay(0.25)
	_bonus_tween.tween_property(_bonus_label, "position:y", -46.0, 1.15).from(0.0)


func _refresh_wallet() -> void:
	if save == null:
		return
	if _menu_coins_label != null:
		_menu_coins_label.text = "COINS  %d" % save.coins
	if _menu_best_label != null:
		_menu_best_label.text = "BEST  %d" % save.best_score
	_set_wallet(save.coins)


func _set_wallet(coins: int) -> void:
	if _garage_wallet != null:
		_garage_wallet.text = "COINS  %d" % coins


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


# --- Touch input --------------------------------------------------------

func _release_all() -> void:
	_left_held = false
	_right_held = false
	steer_axis = 0.0
	gas_held = false
	brake_held = false
	handbrake_held = false
	horn_held = false


func _update_steer() -> void:
	steer_axis = (1.0 if _right_held else 0.0) - (1.0 if _left_held else 0.0)


func _on_left_down() -> void:
	_left_held = true
	_update_steer()


func _on_left_up() -> void:
	_left_held = false
	_update_steer()


func _on_right_down() -> void:
	_right_held = true
	_update_steer()


func _on_right_up() -> void:
	_right_held = false
	_update_steer()


func _on_gas_down() -> void:
	gas_held = true


func _on_gas_up() -> void:
	gas_held = false


func _on_brake_down() -> void:
	brake_held = true


func _on_brake_up() -> void:
	brake_held = false


func _on_handbrake_down() -> void:
	handbrake_held = true
	ui_click.emit()


func _on_handbrake_up() -> void:
	handbrake_held = false


func _on_horn_down() -> void:
	horn_held = true
	ui_click.emit()


func _on_horn_up() -> void:
	horn_held = false


func _on_headlights_toggled(on: bool) -> void:
	headlights_on = on
	ui_click.emit()
	headlights_toggled.emit(on)


# --- UI construction helpers -------------------------------------------

func _make_bold_font() -> Font:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.9
	return fv


func _make_label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", _bold_font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.72))
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	return l


func _style_box(bg: Color, radius: int, border: Color, border_width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.anti_aliasing = true
	return sb


func _make_button(text: String, size: Vector2, bg: Color, border: Color, radius: int, font_size := 28, icon: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.size = size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_override("font", _bold_font)
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))
	b.add_theme_constant_override("outline_size", 5)
	if icon != null:
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(minf(size.x, size.y) * 0.5))
	elif not text.is_empty():
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pressed_bg := Color(minf(1.0, bg.r + 0.25), minf(1.0, bg.g + 0.25), minf(1.0, bg.b + 0.25), minf(1.0, bg.a + 0.3))
	var active_border := Color(minf(1.0, border.r + 0.3), minf(1.0, border.g + 0.3), minf(1.0, border.b + 0.3), minf(1.0, border.a + 0.3))
	b.add_theme_stylebox_override("normal", _style_box(bg, radius, border, 3))
	b.add_theme_stylebox_override("hover", _style_box(Color(bg.r, bg.g, bg.b, minf(1.0, bg.a + 0.05)), radius, border, 3))
	b.add_theme_stylebox_override("pressed", _style_box(pressed_bg, radius, active_border, 4))
	b.add_theme_stylebox_override("disabled", _style_box(Color(0.35, 0.37, 0.42, 0.55), radius, Color(1, 1, 1, 0.2), 2))
	b.add_theme_stylebox_override("focus", _style_box(Color(0, 0, 0, 0), radius, Color(0, 0, 0, 0), 0))
	b.pressed.connect(func() -> void: ui_click.emit())
	return b


func _anchor_bottom_left(ctrl: Control, left: float, bottom_margin: float, size: Vector2) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_right = 0.0
	ctrl.anchor_top = 1.0
	ctrl.anchor_bottom = 1.0
	ctrl.offset_left = left
	ctrl.offset_right = left + size.x
	ctrl.offset_top = -bottom_margin - size.y
	ctrl.offset_bottom = -bottom_margin


func _anchor_bottom_right(ctrl: Control, right_margin: float, bottom_margin: float, size: Vector2) -> void:
	ctrl.anchor_left = 1.0
	ctrl.anchor_right = 1.0
	ctrl.anchor_top = 1.0
	ctrl.anchor_bottom = 1.0
	ctrl.offset_left = -right_margin - size.x
	ctrl.offset_right = -right_margin
	ctrl.offset_top = -bottom_margin - size.y
	ctrl.offset_bottom = -bottom_margin


func _anchor_top_left(ctrl: Control, left: float, top: float, size: Vector2) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_right = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_bottom = 0.0
	ctrl.offset_left = left
	ctrl.offset_right = left + size.x
	ctrl.offset_top = top
	ctrl.offset_bottom = top + size.y


func _anchor_top_right(ctrl: Control, right_margin: float, top: float, size: Vector2) -> void:
	ctrl.anchor_left = 1.0
	ctrl.anchor_right = 1.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_bottom = 0.0
	ctrl.offset_left = -right_margin - size.x
	ctrl.offset_right = -right_margin
	ctrl.offset_top = top
	ctrl.offset_bottom = top + size.y


func _make_overlay(dim: float) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.04, 0.09, dim)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(bg)
	return overlay


# --- Top-level UI -------------------------------------------------------

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_speed_lines = SpeedLinesControl.new()
	_speed_lines.name = "SpeedLines"
	_speed_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_speed_lines)

	# --- Top-right: classic score / record panel ---
	var panel := ScorePanel.new()
	panel.name = "ScorePanel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -366.0
	panel.offset_right = -18.0
	panel.offset_top = 14.0
	panel.offset_bottom = 98.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	_score_label = _make_label("0", 34)
	_score_label.name = "ScoreLabel"
	_score_label.position = Vector2(78.0, 12.0)
	_score_label.size = Vector2(150.0, 42.0)
	_score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_score_label)
	_best_label = _make_label("RECORD  0", 16, Color(0.82, 0.78, 0.68))
	_best_label.name = "BestLabel"
	_best_label.position = Vector2(78.0, 50.0)
	_best_label.size = Vector2(252.0, 24.0)
	panel.add_child(_best_label)

	# --- Bonus popup (overtake / near miss) ---
	_bonus_label = _make_label("", 34, Color(1.0, 0.86, 0.3))
	_bonus_label.anchor_left = 0.5
	_bonus_label.anchor_right = 0.5
	_bonus_label.anchor_top = 0.22
	_bonus_label.anchor_bottom = 0.22
	_bonus_label.offset_left = -320.0
	_bonus_label.offset_right = 320.0
	_bonus_label.offset_top = 0.0
	_bonus_label.offset_bottom = 60.0
	_bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_label.modulate.a = 0.0
	_root.add_child(_bonus_label)

	# --- Speedometer (bottom-centre) ---
	_speedometer = Speedometer.new()
	_speedometer.name = "Speedometer"
	_speedometer.anchor_left = 0.5
	_speedometer.anchor_right = 0.5
	_speedometer.anchor_top = 1.0
	_speedometer.anchor_bottom = 1.0
	_speedometer.offset_left = -160.0
	_speedometer.offset_right = 160.0
	_speedometer.offset_top = -226.0
	_speedometer.offset_bottom = -10.0
	_root.add_child(_speedometer)

	_build_controls()
	_build_menu()
	_build_pause()
	_build_game_over()
	_build_garage()
	_build_settings()


func _build_controls() -> void:
	_controls_root = Control.new()
	_controls_root.name = "Controls"
	_controls_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_controls_root)

	# --- Top-left: pause and camera switch ---
	var top_size := Vector2(94.0, 78.0)
	_pause_button = ClassicButton.new(ClassicButton.Icon.PAUSE, "", top_size, true)
	_pause_button.name = "PauseButton"
	_anchor_top_left(_pause_button, 18.0, 16.0, top_size)
	_controls_root.add_child(_pause_button)
	_pause_button.pressed.connect(func() -> void:
		ui_click.emit()
		pause_pressed.emit())

	var camera_button := ClassicButton.new(ClassicButton.Icon.CAMERA, "", top_size, true)
	camera_button.name = "CameraButton"
	_anchor_top_left(camera_button, 18.0 + 94.0 + 12.0, 16.0, top_size)
	_controls_root.add_child(camera_button)
	camera_button.pressed.connect(func() -> void:
		ui_click.emit()
		camera_pressed.emit())

	# --- Right side, top to bottom: headlights, horn, handbrake ---
	var col_right := 18.0
	var col_size := Vector2(98.0, 86.0)
	var col_top := 116.0
	var col_gap := 10.0
	var lights := ClassicButton.new(ClassicButton.Icon.LIGHTS, "LIGHTS", col_size)
	lights.name = "HeadlightsButton"
	lights.toggle_mode = true
	lights.button_pressed = true
	_anchor_top_right(lights, col_right, col_top, col_size)
	_controls_root.add_child(lights)
	lights.toggled.connect(_on_headlights_toggled)

	var horn := ClassicButton.new(ClassicButton.Icon.HORN, "HORN", col_size)
	horn.name = "HornButton"
	_anchor_top_right(horn, col_right, col_top + (86.0 + col_gap), col_size)
	_controls_root.add_child(horn)
	horn.button_down.connect(_on_horn_down)
	horn.button_up.connect(_on_horn_up)

	var handbrake := ClassicButton.new(ClassicButton.Icon.HANDBRAKE, "HANDBRAKE", col_size, false, true)
	handbrake.name = "HandbrakeButton"
	_anchor_top_right(handbrake, col_right, col_top + (86.0 + col_gap) * 2.0, col_size)
	_controls_root.add_child(handbrake)
	handbrake.button_down.connect(_on_handbrake_down)
	handbrake.button_up.connect(_on_handbrake_up)

	# --- Bottom-left: steering arrows (press and hold) ---
	var arrow_size := Vector2(132.0, 94.0)
	var left_button := ClassicButton.new(ClassicButton.Icon.ARROW_LEFT, "", arrow_size, true)
	left_button.name = "SteerLeftButton"
	_anchor_bottom_left(left_button, 18.0, 20.0, arrow_size)
	_controls_root.add_child(left_button)
	var right_button := ClassicButton.new(ClassicButton.Icon.ARROW_RIGHT, "", arrow_size, true)
	right_button.name = "SteerRightButton"
	_anchor_bottom_left(right_button, 18.0 + 132.0 + 16.0, 20.0, arrow_size)
	_controls_root.add_child(right_button)

	# --- Bottom-right: brake and gas pedals ---
	var gas_size := Vector2(112.0, 172.0)
	var gas_button := ClassicButton.new(ClassicButton.Icon.GAS, "GAS", gas_size)
	gas_button.name = "GasButton"
	_anchor_bottom_right(gas_button, 16.0, 14.0, gas_size)
	_controls_root.add_child(gas_button)

	var brake_size := Vector2(108.0, 136.0)
	var brake_button := ClassicButton.new(ClassicButton.Icon.BRAKE, "BRAKE", brake_size)
	brake_button.name = "BrakeButton"
	_anchor_bottom_right(brake_button, 16.0 + 112.0 + 12.0, 14.0, brake_size)
	_controls_root.add_child(brake_button)

	left_button.button_down.connect(_on_left_down)
	left_button.button_up.connect(_on_left_up)
	right_button.button_down.connect(_on_right_down)
	right_button.button_up.connect(_on_right_up)
	gas_button.button_down.connect(_on_gas_down)
	gas_button.button_up.connect(_on_gas_up)
	brake_button.button_down.connect(_on_brake_down)
	brake_button.button_up.connect(_on_brake_up)


func _build_menu() -> void:
	_menu_root = _make_overlay(0.32)
	_root.add_child(_menu_root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(720.0, 0.0)
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)

	var title := _make_label("TRAFFIC RACER 3D", 74, Color(1.0, 0.86, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := _make_label("IRANIAN HIGHWAY RACING", 26, Color(0.9, 0.95, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 48)
	stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(stats_row)
	_menu_best_label = _make_label("BEST  0", 24, Color(1.0, 0.86, 0.35))
	stats_row.add_child(_menu_best_label)
	_menu_coins_label = _make_label("COINS  0", 24, Color(0.6, 0.95, 0.7))
	stats_row.add_child(_menu_coins_label)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 10.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)

	var start_button := _make_button("START", Vector2(360.0, 84.0), Color(0.16, 0.72, 0.36, 0.88), Color(0.8, 1.0, 0.84, 0.8), 30, 38)
	start_button.name = "StartButton"
	start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(start_button)
	start_button.pressed.connect(func() -> void: start_pressed.emit())

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var garage_button := _make_button("GARAGE", Vector2(220.0, 68.0), Color(0.2, 0.45, 0.85, 0.85), Color(0.8, 0.9, 1.0, 0.75), 24, 28)
	garage_button.name = "MenuGarageButton"
	row.add_child(garage_button)
	garage_button.pressed.connect(func() -> void: garage_pressed.emit())
	var settings_button := _make_button("SETTINGS", Vector2(220.0, 68.0), Color(1.0, 1.0, 1.0, 0.16), Color(1.0, 1.0, 1.0, 0.5), 24, 28)
	settings_button.name = "MenuSettingsButton"
	row.add_child(settings_button)
	settings_button.pressed.connect(func() -> void: settings_pressed.emit())

	var hint := _make_label("Hold GAS to speed up. Steer left and right to dodge traffic.\nBrake to slow down. Close passes and overtakes score extra points and coins.", 21, Color(0.86, 0.92, 1.0))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	var keys := _make_label("Keyboard: W / S = gas / brake,  A / D = steer", 19, Color(0.75, 0.82, 0.9))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(keys)


func _build_pause() -> void:
	_pause_root = _make_overlay(0.55)
	_pause_root.name = "PauseOverlay"
	_pause_root.visible = false
	_root.add_child(_pause_root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460.0, 0.0)
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)
	var title := _make_label("PAUSED", 64, Color(1.0, 0.9, 0.5))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var resume_button := _make_button("RESUME", Vector2(360.0, 80.0), Color(0.16, 0.72, 0.36, 0.88), Color(0.8, 1.0, 0.84, 0.8), 28, 34)
	resume_button.name = "ResumeButton"
	resume_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(resume_button)
	resume_button.pressed.connect(func() -> void: resume_pressed.emit())
	var restart_button := _make_button("RESTART", Vector2(360.0, 72.0), Color(0.2, 0.45, 0.85, 0.85), Color(0.8, 0.9, 1.0, 0.75), 26, 30)
	restart_button.name = "PauseRestartButton"
	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(restart_button)
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	var menu_button := _make_button("MAIN MENU", Vector2(360.0, 68.0), Color(1.0, 1.0, 1.0, 0.14), Color(1.0, 1.0, 1.0, 0.45), 24, 28)
	menu_button.name = "PauseMenuButton"
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(menu_button)
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())


func _build_game_over() -> void:
	_over_root = _make_overlay(0.55)
	_over_root.name = "GameOverOverlay"
	_over_root.visible = false
	_root.add_child(_over_root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(580.0, 0.0)
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)

	_over_title = _make_label("CRASHED!", 60, Color(1.0, 0.42, 0.36))
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_title)
	_new_best_label = _make_label("NEW BEST!", 28, Color(1.0, 0.86, 0.35))
	_new_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_best_label.visible = false
	box.add_child(_new_best_label)
	var score_caption := _make_label("SCORE", 22, Color(0.82, 0.88, 0.96))
	score_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(score_caption)
	_over_score = _make_label("0", 66)
	_over_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_score)
	_over_distance = _make_label("DISTANCE   0 m", 25, Color(0.9, 0.95, 1.0))
	_over_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_distance)
	_over_best = _make_label("BEST RECORD   0", 25, Color(1.0, 0.86, 0.35))
	_over_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_best)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 10.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var retry_button := _make_button("RETRY", Vector2(240.0, 76.0), Color(0.16, 0.72, 0.36, 0.88), Color(0.8, 1.0, 0.84, 0.8), 26, 32)
	retry_button.name = "RetryButton"
	row.add_child(retry_button)
	retry_button.pressed.connect(func() -> void: retry_pressed.emit())
	var garage_button := _make_button("GARAGE", Vector2(220.0, 76.0), Color(0.2, 0.45, 0.85, 0.85), Color(0.8, 0.9, 1.0, 0.75), 26, 28)
	garage_button.name = "OverGarageButton"
	row.add_child(garage_button)
	garage_button.pressed.connect(func() -> void: garage_pressed.emit())

	var menu_button := _make_button("MAIN MENU", Vector2(300.0, 62.0), Color(1.0, 1.0, 1.0, 0.14), Color(1.0, 1.0, 1.0, 0.45), 22, 26)
	menu_button.name = "MenuButton"
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(menu_button)
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())


# --- Garage -------------------------------------------------------------

func _build_garage() -> void:
	_garage_root = _make_overlay(0.72)
	_garage_root.name = "GarageOverlay"
	_garage_root.visible = false
	_root.add_child(_garage_root)

	var title := _make_label("GARAGE", 44, Color(1.0, 0.86, 0.35))
	title.position = Vector2(34.0, 12.0)
	title.size = Vector2(400.0, 54.0)
	_garage_root.add_child(title)

	_garage_wallet = _make_label("COINS  0", 26, Color(0.6, 0.95, 0.7))
	_garage_wallet.anchor_left = 1.0
	_garage_wallet.anchor_right = 1.0
	_garage_wallet.offset_left = -430.0
	_garage_wallet.offset_right = -210.0
	_garage_wallet.offset_top = 22.0
	_garage_wallet.offset_bottom = 58.0
	_garage_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_garage_root.add_child(_garage_wallet)

	var back_button := _make_button("BACK", Vector2(150.0, 50.0), Color(1.0, 1.0, 1.0, 0.16), Color(1.0, 1.0, 1.0, 0.5), 18, 22)
	back_button.name = "GarageBackButton"
	back_button.anchor_left = 1.0
	back_button.anchor_right = 1.0
	back_button.offset_left = -174.0
	back_button.offset_right = -24.0
	back_button.offset_top = 18.0
	back_button.offset_bottom = 68.0
	_garage_root.add_child(back_button)
	back_button.pressed.connect(func() -> void:
		show_garage(false)
		garage_closed.emit())

	# --- Left column: 3D preview, name, specs ---
	_preview_container = SubViewportContainer.new()
	_preview_container.name = "CarPreview"
	_preview_container.stretch = true
	_preview_container.anchor_left = 0.03
	_preview_container.anchor_right = 0.48
	_preview_container.anchor_top = 0.14
	_preview_container.anchor_bottom = 0.57
	_preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage_root.add_child(_preview_container)
	_preview_vp = SubViewport.new()
	_preview_vp.own_world_3d = true
	_preview_vp.transparent_bg = false
	_preview_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_preview_vp.size = Vector2i(560, 300)
	_preview_container.add_child(_preview_vp)
	_build_preview_world()

	var prev_button := _make_button("<", Vector2(54.0, 84.0), Color(1.0, 1.0, 1.0, 0.16), Color(1.0, 1.0, 1.0, 0.5), 20, 34)
	prev_button.name = "CarPrevButton"
	prev_button.anchor_left = 0.03
	prev_button.anchor_top = 0.34
	prev_button.offset_left = -60.0
	prev_button.offset_right = -6.0
	prev_button.offset_top = 0.0
	prev_button.offset_bottom = 84.0
	_garage_root.add_child(prev_button)
	prev_button.pressed.connect(_on_car_step.bind(-1))
	var next_button := _make_button(">", Vector2(54.0, 84.0), Color(1.0, 1.0, 1.0, 0.16), Color(1.0, 1.0, 1.0, 0.5), 20, 34)
	next_button.name = "CarNextButton"
	next_button.anchor_left = 0.48
	next_button.anchor_top = 0.34
	next_button.offset_left = 6.0
	next_button.offset_right = 60.0
	next_button.offset_top = 0.0
	next_button.offset_bottom = 84.0
	_garage_root.add_child(next_button)
	next_button.pressed.connect(_on_car_step.bind(1))

	_garage_name = _make_label("PEUGEOT 206", 36, Color.WHITE)
	_garage_name.anchor_left = 0.03
	_garage_name.anchor_right = 0.48
	_garage_name.anchor_top = 0.58
	_garage_name.anchor_bottom = 0.58
	_garage_name.offset_top = 0.0
	_garage_name.offset_bottom = 48.0
	_garage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garage_root.add_child(_garage_name)

	_garage_desc = _make_label("", 18, Color(0.85, 0.9, 0.98))
	_garage_desc.anchor_left = 0.03
	_garage_desc.anchor_right = 0.48
	_garage_desc.anchor_top = 0.58
	_garage_desc.anchor_bottom = 0.58
	_garage_desc.offset_top = 50.0
	_garage_desc.offset_bottom = 78.0
	_garage_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garage_desc.clip_text = true
	_garage_root.add_child(_garage_desc)

	_garage_price = _make_label("OWNED", 24, Color(1.0, 0.86, 0.35))
	_garage_price.anchor_left = 0.03
	_garage_price.anchor_right = 0.48
	_garage_price.anchor_top = 0.58
	_garage_price.anchor_bottom = 0.58
	_garage_price.offset_top = 80.0
	_garage_price.offset_bottom = 112.0
	_garage_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garage_root.add_child(_garage_price)

	var specs := VBoxContainer.new()
	specs.name = "Specs"
	specs.anchor_left = 0.06
	specs.anchor_right = 0.45
	specs.anchor_top = 0.66
	specs.anchor_bottom = 0.95
	specs.add_theme_constant_override("separation", 6)
	specs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage_root.add_child(specs)
	for key in ["vmax", "accel", "brake", "grip", "steer"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title_text := {"vmax": "TOP SPEED", "accel": "ACCELERATION", "brake": "BRAKES", "grip": "GRIP", "steer": "HANDLING"}[key] as String
		var l := _make_label(title_text, 17, Color(0.86, 0.9, 0.97))
		l.custom_minimum_size = Vector2(150.0, 0.0)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(200.0, 16.0)
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _style_box(Color(1, 1, 1, 0.14), 8, Color(0, 0, 0, 0), 0))
		bar.add_theme_stylebox_override("fill", _style_box(Color(0.35, 0.82, 0.62), 8, Color(0, 0, 0, 0), 0))
		row.add_child(bar)
		var v := _make_label("", 17, Color(1.0, 0.9, 0.6))
		v.custom_minimum_size = Vector2(84.0, 0.0)
		row.add_child(v)
		specs.add_child(row)
		_spec_bars[key] = bar
		_spec_values[key] = v

	# --- Right column: purchase, paint, upgrades ---
	var right := VBoxContainer.new()
	right.name = "GarageRight"
	right.anchor_left = 0.52
	right.anchor_right = 0.97
	right.anchor_top = 0.13
	right.anchor_bottom = 0.95
	right.add_theme_constant_override("separation", 10)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage_root.add_child(right)

	_garage_action = _make_button("SELECT", Vector2(0.0, 66.0), Color(0.16, 0.72, 0.36, 0.88), Color(0.8, 1.0, 0.84, 0.8), 22, 30)
	_garage_action.name = "CarActionButton"
	_garage_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_garage_action)
	_garage_action.pressed.connect(_on_car_action)

	_garage_msg = _make_label("", 20, Color(1.0, 0.55, 0.45))
	_garage_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_garage_msg)

	var paint_title := _make_label("PAINT", 22, Color(0.9, 0.94, 1.0))
	right.add_child(paint_title)
	_swatch_box = HBoxContainer.new()
	_swatch_box.add_theme_constant_override("separation", 10)
	_swatch_box.custom_minimum_size = Vector2(0.0, 52.0)
	_swatch_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_swatch_box)

	var up_title := _make_label("UPGRADES", 22, Color(0.9, 0.94, 1.0))
	right.add_child(up_title)
	_upgrade_box = VBoxContainer.new()
	_upgrade_box.add_theme_constant_override("separation", 8)
	_upgrade_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_upgrade_box)


func _build_preview_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.15, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.94, 1.0)
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	_preview_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	sun.light_energy = 1.6
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = false
	_preview_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(3.6, 1.9, 5.2)
	cam.fov = 38.0
	cam.look_at_from_position(Vector3(3.6, 1.9, 5.2), Vector3(0.0, 0.75, 0.0), Vector3.UP)
	_preview_vp.add_child(cam)
	cam.current = true
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.0, 9.0)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.18, 0.21, 0.28)
	floor_mat.roughness = 0.35
	floor_mat.metallic = 0.25
	floor_mesh.material_override = floor_mat
	floor_mesh.position = Vector3(0, -0.01, 0)
	_preview_vp.add_child(floor_mesh)


func _index_of(car_id: String) -> int:
	var idx := CarDatabase.CAR_ORDER.find(car_id)
	return maxi(0, idx)


func _garage_current_id() -> String:
	return CarDatabase.CAR_ORDER[clampi(_garage_index, 0, CarDatabase.CAR_ORDER.size() - 1)]


func _on_car_step(dir: int) -> void:
	_garage_index = posmod(_garage_index + dir, CarDatabase.CAR_ORDER.size())
	_garage_msg.text = ""
	_refresh_garage()


func _on_car_action() -> void:
	if save == null:
		return
	var id := _garage_current_id()
	if save.is_owned(id):
		if save.select_car(id):
			_garage_msg.text = "SELECTED"
			_garage_msg.add_theme_color_override("font_color", Color(0.6, 0.95, 0.7))
			garage_changed.emit(id, save.current_color(id))
	else:
		if save.buy_car(id):
			_garage_msg.text = "PURCHASED!"
			_garage_msg.add_theme_color_override("font_color", Color(0.6, 0.95, 0.7))
			garage_changed.emit(id, save.current_color(id))
		else:
			_garage_msg.text = "NOT ENOUGH COINS"
			_garage_msg.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	_refresh_garage()


func _on_paint_pressed(index: int) -> void:
	if save == null:
		return
	var id := _garage_current_id()
	save.set_paint(id, index)
	_refresh_garage()
	garage_changed.emit(id, save.current_color(id))


func _on_upgrade_pressed(stat: String) -> void:
	if save == null:
		return
	var id := _garage_current_id()
	if save.buy_upgrade(id, stat):
		_garage_msg.text = "%s UPGRADED" % CarDatabase.UPGRADE_NAMES[stat]
		_garage_msg.add_theme_color_override("font_color", Color(0.6, 0.95, 0.7))
		garage_changed.emit(id, save.current_color(id))
	else:
		_garage_msg.text = "NOT ENOUGH COINS"
		_garage_msg.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	_refresh_garage()


func _refresh_garage() -> void:
	if save == null:
		return
	var id := _garage_current_id()
	var spec := CarDatabase.get_spec(id)
	var color := save.current_color(id)
	_set_wallet(save.coins)
	_garage_name.text = str(spec["name"])
	_garage_desc.text = str(spec.get("desc", ""))
	var owned := save.is_owned(id)
	var selected := save.selected == id
	if owned:
		_garage_price.text = "SELECTED" if selected else "OWNED"
		_garage_price.add_theme_color_override("font_color", Color(0.6, 0.95, 0.7) if selected else Color(1.0, 0.86, 0.35))
		_garage_action.text = "SELECTED" if selected else "SELECT"
		_garage_action.disabled = selected
	else:
		_garage_price.text = "PRICE  %d COINS" % int(spec["price"])
		_garage_price.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
		_garage_action.text = "BUY  %d" % int(spec["price"])
		_garage_action.disabled = save.coins < int(spec["price"])

	# Spec bars (with upgrades applied for owned cars).
	var stats := save.effective_stats(id) if owned else CarDatabase.effective_stats(id, {})
	_set_spec("vmax", float(stats["vmax"]) / 80.0, "%d km/h" % int(round(float(stats["vmax"]) * 3.6)))
	_set_spec("accel", float(stats["accel"]) / 5.0, "%.1f m/s2" % float(stats["accel"]))
	_set_spec("brake", float(stats["brake"]) / 12.0, "%.1f m/s2" % float(stats["brake"]))
	_set_spec("grip", float(stats["grip"]) / 11.5, "%.1f" % float(stats["grip"]))
	_set_spec("steer", float(stats["steer"]) / 4.5, "%.1f" % float(stats["steer"]))

	# Paint swatches.
	for child in _swatch_box.get_children():
		_swatch_box.remove_child(child)
		child.queue_free()
	_paint_buttons.clear()
	var colors: Array = spec["colors"]
	var current_paint := save.paint_index(id)
	for i in colors.size():
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(52.0, 52.0)
		swatch.focus_mode = Control.FOCUS_NONE
		var c: Color = colors[i]
		var border := Color(1.0, 0.86, 0.3) if i == current_paint else Color(1, 1, 1, 0.35)
		var bw := 4 if i == current_paint else 2
		swatch.add_theme_stylebox_override("normal", _style_box(c, 26, border, bw))
		swatch.add_theme_stylebox_override("hover", _style_box(c.lightened(0.12), 26, Color(1, 1, 1, 0.8), 3))
		swatch.add_theme_stylebox_override("pressed", _style_box(c.darkened(0.1), 26, Color(1, 1, 1, 0.9), 4))
		swatch.add_theme_stylebox_override("focus", _style_box(Color(0, 0, 0, 0), 26, Color(0, 0, 0, 0), 0))
		_swatch_box.add_child(swatch)
		swatch.pressed.connect(_on_paint_pressed.bind(i))
		_paint_buttons.append(swatch)

	# Upgrade rows.
	for child in _upgrade_box.get_children():
		_upgrade_box.remove_child(child)
		child.queue_free()
	_upgrade_buttons.clear()
	_upgrade_labels.clear()
	for stat in CarDatabase.UPGRADE_TYPES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := _make_label("", 19, Color(0.92, 0.95, 1.0))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var btn := _make_button("", Vector2(186.0, 48.0), Color(0.2, 0.5, 0.85, 0.82), Color(0.82, 0.92, 1.0, 0.75), 16, 20)
		btn.name = "Upgrade_" + stat
		row.add_child(btn)
		_upgrade_box.add_child(row)
		_upgrade_buttons[stat] = btn
		_upgrade_labels[stat] = label
		btn.pressed.connect(_on_upgrade_pressed.bind(stat))
	_refresh_upgrades(id)
	_rebuild_preview(id, color)


func _set_spec(key: String, ratio: float, value_text: String) -> void:
	var bar: ProgressBar = _spec_bars.get(key)
	if bar != null:
		bar.value = clampf(ratio, 0.0, 1.0) * 100.0
	var v: Label = _spec_values.get(key)
	if v != null:
		v.text = value_text


func _refresh_upgrades(car_id: String) -> void:
	var owned := save.is_owned(car_id)
	for stat in CarDatabase.UPGRADE_TYPES:
		var level := save.upgrade_level(car_id, stat)
		var label: Label = _upgrade_labels.get(stat)
		var btn: Button = _upgrade_buttons.get(stat)
		if label == null or btn == null:
			continue
		label.text = "%s    LV %d / %d" % [CarDatabase.UPGRADE_NAMES[stat], level, CarDatabase.MAX_UPGRADE_LEVEL]
		var cost := save.upgrade_cost(car_id, stat)
		if not owned:
			btn.text = "LOCKED"
			btn.disabled = true
		elif cost < 0:
			btn.text = "MAXED"
			btn.disabled = true
		else:
			btn.text = "%d" % cost
			btn.disabled = save.coins < cost


func _rebuild_preview(car_id: String, color: Color) -> void:
	if _preview_car != null and is_instance_valid(_preview_car):
		_preview_vp.remove_child(_preview_car)
		_preview_car.queue_free()
	_preview_car = Node3D.new()
	_preview_car.name = "PreviewCar"
	_preview_vp.add_child(_preview_car)
	CarVisuals.build_car(_preview_car, car_id, color, true)
	_preview_car.rotation.y = 0.6


# --- Settings -----------------------------------------------------------

func _build_settings() -> void:
	_settings_root = _make_overlay(0.72)
	_settings_root.name = "SettingsOverlay"
	_settings_root.visible = false
	_root.add_child(_settings_root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(680.0, 0.0)
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)

	var title := _make_label("SETTINGS", 56, Color(1.0, 0.86, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var music_row := _make_slider_row("MUSIC VOLUME", box)
	_music_slider = music_row["slider"]
	_music_slider.name = "MusicSlider"
	_music_value = music_row["value"]
	_music_slider.value_changed.connect(_on_audio_slider_changed)
	var sfx_row := _make_slider_row("SFX VOLUME", box)
	_sfx_slider = sfx_row["slider"]
	_sfx_slider.name = "SfxSlider"
	_sfx_value = sfx_row["value"]
	_sfx_slider.value_changed.connect(_on_audio_slider_changed)
	var sens_row := _make_slider_row("STEERING SENSITIVITY", box)
	_sens_slider = sens_row["slider"]
	_sens_slider.name = "SensitivitySlider"
	_sens_value = sens_row["value"]
	_sens_slider.min_value = 50.0
	_sens_slider.max_value = 150.0
	_sens_slider.step = 5.0
	_sens_slider.value_changed.connect(_on_sensitivity_changed)

	var hint := _make_label("Changes are saved automatically.", 18, Color(0.8, 0.86, 0.95))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	var back_button := _make_button("BACK", Vector2(300.0, 70.0), Color(0.16, 0.72, 0.36, 0.88), Color(0.8, 1.0, 0.84, 0.8), 24, 30)
	back_button.name = "SettingsBackButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back_button)
	back_button.pressed.connect(func() -> void:
		show_settings(false)
		settings_closed.emit())


func _make_slider_row(title_text: String, parent: VBoxContainer) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _make_label(title_text, 22, Color(0.9, 0.94, 1.0))
	l.custom_minimum_size = Vector2(300.0, 0.0)
	row.add_child(l)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(260.0, 40.0)
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var value := _make_label("70%", 22, Color(1.0, 0.9, 0.6))
	value.custom_minimum_size = Vector2(70.0, 0.0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	parent.add_child(row)
	return {"slider": slider, "value": value}


func _refresh_settings_ui() -> void:
	if save == null or _music_slider == null:
		return
	_music_slider.set_value_no_signal(save.music_volume * 100.0)
	_sfx_slider.set_value_no_signal(save.sfx_volume * 100.0)
	_sens_slider.set_value_no_signal(save.steer_sensitivity * 100.0)
	_update_settings_labels()


func _update_settings_labels() -> void:
	if save == null:
		return
	_music_value.text = "%d%%" % int(round(save.music_volume * 100.0))
	_sfx_value.text = "%d%%" % int(round(save.sfx_volume * 100.0))
	_sens_value.text = "%.2fx" % save.steer_sensitivity


func _on_audio_slider_changed(_value: float) -> void:
	if save == null:
		return
	save.set_audio(_music_slider.value / 100.0, _sfx_slider.value / 100.0)
	_update_settings_labels()
	settings_changed.emit()


func _on_sensitivity_changed(_value: float) -> void:
	if save == null:
		return
	save.set_steer_sensitivity(_sens_slider.value / 100.0)
	_update_settings_labels()
	settings_changed.emit()
