class_name GameHud
extends CanvasLayer
## On-screen display and mobile touch controls.
## Built in code so the layout uses anchors and fits every landscape screen.

signal start_pressed
signal retry_pressed
signal menu_pressed

const STEER_ICON_LEFT := preload("res://assets/icons/steer_left.svg")
const STEER_ICON_RIGHT := preload("res://assets/icons/steer_right.svg")

# Input state read by the game controller every frame.
var steer_axis := 0.0
var gas_held := false
var brake_held := false

var _left_held := false
var _right_held := false

var _root: Control
var _score_label: Label
var _distance_label: Label
var _speed_label: Label
var _best_label: Label
var _bonus_label: Label
var _controls_root: Control
var _menu_root: Control
var _over_root: Control
var _over_title: Label
var _over_score: Label
var _over_distance: Label
var _over_best: Label
var _new_best_label: Label
var _bold_font: Font
var _bonus_tween: Tween


func _ready() -> void:
	_bold_font = _make_bold_font()
	_build_ui()
	show_menu(true)
	show_game_over(false)
	set_playing(false)


# --- Public API ---------------------------------------------------------

func set_runtime(score: float, distance: float, speed_mps: float, best: int) -> void:
	_score_label.text = "SCORE  %d" % int(score)
	_distance_label.text = "%d m" % int(distance)
	_speed_label.text = "%d km/h" % int(round(speed_mps * 3.6))
	_best_label.text = "BEST  %d" % best


func set_playing(playing: bool) -> void:
	_controls_root.visible = playing
	if not playing:
		_release_all()


func show_menu(show: bool) -> void:
	_menu_root.visible = show


func game_over_visible() -> bool:
	return _over_root.visible


func show_game_over(show: bool, score := 0.0, distance := 0.0, best := 0, new_best := false) -> void:
	_over_root.visible = show
	if not show:
		return
	_over_score.text = "%d" % int(score)
	_over_distance.text = "DISTANCE   %d m" % int(distance)
	_over_best.text = "BEST   %d" % best
	_new_best_label.visible = new_best
	_over_title.text = "NEW BEST!" if new_best else "CRASHED!"
	_over_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if new_best else Color(1.0, 0.42, 0.36))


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


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


# --- Input handling -----------------------------------------------------

func _release_all() -> void:
	_left_held = false
	_right_held = false
	steer_axis = 0.0
	gas_held = false
	brake_held = false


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


# --- UI construction ----------------------------------------------------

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
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))
	b.add_theme_constant_override("outline_size", 5)
	if icon != null:
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(minf(size.x, size.y) * 0.5))
	elif not text.is_empty():
		# Compensate for the missing icon so the label stays centred.
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pressed_bg := Color(minf(1.0, bg.r + 0.25), minf(1.0, bg.g + 0.25), minf(1.0, bg.b + 0.25), minf(1.0, bg.a + 0.3))
	var active_border := Color(minf(1.0, border.r + 0.3), minf(1.0, border.g + 0.3), minf(1.0, border.b + 0.3), minf(1.0, border.a + 0.3))
	b.add_theme_stylebox_override("normal", _style_box(bg, radius, border, 3))
	b.add_theme_stylebox_override("hover", _style_box(Color(bg.r, bg.g, bg.b, minf(1.0, bg.a + 0.05)), radius, border, 3))
	b.add_theme_stylebox_override("pressed", _style_box(pressed_bg, radius, active_border, 4))
	b.add_theme_stylebox_override("focus", _style_box(Color(0, 0, 0, 0), radius, Color(0, 0, 0, 0), 0))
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


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- Top-left: score and distance ---
	var score_box := VBoxContainer.new()
	score_box.anchor_left = 0.0
	score_box.anchor_right = 0.0
	score_box.anchor_top = 0.0
	score_box.anchor_bottom = 0.0
	score_box.offset_left = 26.0
	score_box.offset_top = 12.0
	score_box.offset_right = 430.0
	score_box.offset_bottom = 130.0
	score_box.add_theme_constant_override("separation", -2)
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(score_box)
	_score_label = _make_label("SCORE  0", 36)
	score_box.add_child(_score_label)
	_distance_label = _make_label("0 m", 24, Color(0.88, 0.94, 1.0))
	score_box.add_child(_distance_label)

	# --- Top-right: best score ---
	_best_label = _make_label("BEST  0", 24, Color(1.0, 0.86, 0.35))
	_best_label.anchor_left = 1.0
	_best_label.anchor_right = 1.0
	_best_label.anchor_top = 0.0
	_best_label.anchor_bottom = 0.0
	_best_label.offset_left = -430.0
	_best_label.offset_right = -26.0
	_best_label.offset_top = 16.0
	_best_label.offset_bottom = 56.0
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_best_label)

	# --- Top-centre: speed ---
	_speed_label = _make_label("0 km/h", 44)
	_speed_label.anchor_left = 0.5
	_speed_label.anchor_right = 0.5
	_speed_label.anchor_top = 0.0
	_speed_label.anchor_bottom = 0.0
	_speed_label.offset_left = -180.0
	_speed_label.offset_right = 180.0
	_speed_label.offset_top = 8.0
	_speed_label.offset_bottom = 78.0
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_speed_label)

	# --- Bonus popup (overtake / near miss) ---
	_bonus_label = _make_label("", 34, Color(1.0, 0.86, 0.3))
	_bonus_label.anchor_left = 0.5
	_bonus_label.anchor_right = 0.5
	_bonus_label.anchor_top = 0.27
	_bonus_label.anchor_bottom = 0.27
	_bonus_label.offset_left = -320.0
	_bonus_label.offset_right = 320.0
	_bonus_label.offset_top = 0.0
	_bonus_label.offset_bottom = 60.0
	_bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_label.modulate.a = 0.0
	_root.add_child(_bonus_label)

	_build_controls()
	_build_menu()
	_build_game_over()


func _build_controls() -> void:
	_controls_root = Control.new()
	_controls_root.name = "Controls"
	_controls_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_controls_root)

	var steer_size := Vector2(136.0, 136.0)
	var steer_bg := Color(1.0, 1.0, 1.0, 0.13)
	var steer_border := Color(1.0, 1.0, 1.0, 0.42)
	var left_button := _make_button("", steer_size, steer_bg, steer_border, 68, 28, STEER_ICON_LEFT)
	left_button.name = "SteerLeftButton"
	_anchor_bottom_left(left_button, 24.0, 24.0, steer_size)
	_controls_root.add_child(left_button)
	var right_button := _make_button("", steer_size, steer_bg, steer_border, 68, 28, STEER_ICON_RIGHT)
	right_button.name = "SteerRightButton"
	_anchor_bottom_left(right_button, 24.0 + 136.0 + 18.0, 24.0, steer_size)
	_controls_root.add_child(right_button)

	var brake_size := Vector2(128.0, 118.0)
	var brake_button := _make_button("BRAKE", brake_size, Color(0.9, 0.24, 0.2, 0.5), Color(1.0, 0.8, 0.75, 0.55), 28, 26)
	brake_button.name = "BrakeButton"
	_anchor_bottom_right(brake_button, 24.0 + 156.0 + 18.0, 34.0, brake_size)
	_controls_root.add_child(brake_button)

	var gas_size := Vector2(156.0, 156.0)
	var gas_button := _make_button("GAS", gas_size, Color(0.16, 0.72, 0.36, 0.5), Color(0.75, 1.0, 0.8, 0.55), 78, 34)
	gas_button.name = "GasButton"
	_anchor_bottom_right(gas_button, 24.0, 22.0, gas_size)
	_controls_root.add_child(gas_button)

	left_button.button_down.connect(_on_left_down)
	left_button.button_up.connect(_on_left_up)
	right_button.button_down.connect(_on_right_down)
	right_button.button_up.connect(_on_right_up)
	gas_button.button_down.connect(_on_gas_down)
	gas_button.button_up.connect(_on_gas_up)
	brake_button.button_down.connect(_on_brake_down)
	brake_button.button_up.connect(_on_brake_up)


func _build_menu() -> void:
	_menu_root = _make_overlay(0.3)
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
	var subtitle := _make_label("ENDLESS HIGHWAY", 28, Color(0.9, 0.95, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 18.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)

	var start_button := _make_button("START", Vector2(340.0, 88.0), Color(0.16, 0.72, 0.36, 0.85), Color(0.8, 1.0, 0.84, 0.8), 30, 38)
	start_button.name = "StartButton"
	start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(start_button)
	start_button.pressed.connect(func() -> void: start_pressed.emit())

	var hint := _make_label("Hold GAS to speed up. Steer left and right to dodge traffic.\nBrake to slow down. Close passes and overtakes score extra points.", 22, Color(0.86, 0.92, 1.0))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	var keys := _make_label("Keyboard: W / S = gas / brake,  A / D = steer", 20, Color(0.75, 0.82, 0.9))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(keys)


func _build_game_over() -> void:
	_over_root = _make_overlay(0.55)
	_over_root.visible = false
	_root.add_child(_over_root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560.0, 0.0)
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)

	_over_title = _make_label("CRASHED!", 64, Color(1.0, 0.42, 0.36))
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_title)
	_new_best_label = _make_label("NEW BEST!", 30, Color(1.0, 0.86, 0.35))
	_new_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_best_label.visible = false
	box.add_child(_new_best_label)
	var score_caption := _make_label("SCORE", 24, Color(0.82, 0.88, 0.96))
	score_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(score_caption)
	_over_score = _make_label("0", 72)
	_over_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_score)
	_over_distance = _make_label("DISTANCE   0 m", 26, Color(0.9, 0.95, 1.0))
	_over_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_distance)
	_over_best = _make_label("BEST   0", 26, Color(1.0, 0.86, 0.35))
	_over_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_best)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 16.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)

	var retry_button := _make_button("RETRY", Vector2(300.0, 82.0), Color(0.16, 0.72, 0.36, 0.85), Color(0.8, 1.0, 0.84, 0.8), 28, 34)
	retry_button.name = "RetryButton"
	retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(retry_button)
	retry_button.pressed.connect(func() -> void: retry_pressed.emit())

	var menu_button := _make_button("MENU", Vector2(300.0, 68.0), Color(1.0, 1.0, 1.0, 0.14), Color(1.0, 1.0, 1.0, 0.45), 26, 28)
	menu_button.name = "MenuButton"
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(menu_button)
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())
