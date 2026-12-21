class_name Speedometer
extends Control
## Classic analogue speedometer, inspired by vintage sports-car dashboards:
## black matte dial, white markings, chrome bezel, red needle, 0-200 km/h.
## The needle eases toward the real vehicle speed every frame.

const MAX_KMH := 200.0
const MAJOR_STEP := 20
const MINOR_STEP := 10
const RED_ZONE_START := 160.0

var kmh := 0.0            # target speed in km/h
var needle_kmh := 0.0     # smoothed needle position
var max_kmh := MAX_KMH

var _font: Font
var _bold: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300.0, 200.0)
	_font = get_theme_default_font()
	var fv := FontVariation.new()
	fv.base_font = _font
	fv.variation_embolden = 0.8
	_bold = fv
	queue_redraw()


## Sets the displayed speed (km/h). The needle glides toward it in _process.
func set_speed(p_kmh: float) -> void:
	kmh = clampf(p_kmh, 0.0, MAX_KMH)


## Kept for compatibility with the HUD call site; RPM and gear are not shown.
func set_values(p_kmh: float, _rpm_ratio := 0.0, _gear := 1) -> void:
	set_speed(p_kmh)


func _process(delta: float) -> void:
	var diff := kmh - needle_kmh
	if absf(diff) < 0.05:
		if needle_kmh != kmh:
			needle_kmh = kmh
			queue_redraw()
		return
	needle_kmh = lerpf(needle_kmh, kmh, 1.0 - exp(-12.0 * delta))
	queue_redraw()


func _draw() -> void:
	if _font == null:
		_font = get_theme_default_font()
		var fv := FontVariation.new()
		fv.base_font = _font
		fv.variation_embolden = 0.8
		_bold = fv
	var w := size.x
	var h := size.y
	var radius := minf(w * 0.44, h - 58.0)
	var center := Vector2(w * 0.5, h - 34.0)
	var start_angle := PI
	var end_angle := TAU
	var base_half := radius + 15.0

	# --- Chrome housing: half dome on a flat base ---
	var plinth := StyleBoxFlat.new()
	plinth.bg_color = Color(0.10, 0.11, 0.12)
	plinth.set_corner_radius_all(8)
	plinth.border_color = Color(0.02, 0.02, 0.03)
	plinth.set_border_width_all(1)
	plinth.shadow_color = Color(0, 0, 0, 0.55)
	plinth.shadow_size = 8
	plinth.shadow_offset = Vector2(0, 4)
	draw_style_box(plinth, Rect2(center.x - base_half, center.y - 12.0, base_half * 2.0, 22.0))

	# Outer dark rim half disc.
	draw_colored_polygon(_half_disc_points(center, base_half + 3.0, 40), Color(0.06, 0.065, 0.07))
	# Chrome ring.
	draw_colored_polygon(_half_disc_points(center, base_half, 40), Color(0.74, 0.77, 0.80))
	# Chrome highlight (upper left) and shadow band (lower right).
	draw_arc(center, base_half - 4.0, PI * 1.04, PI * 1.55, 28, Color(0.98, 0.99, 1.0, 0.85), 2.4, true)
	draw_arc(center, base_half - 4.0, PI * 1.62, PI * 1.96, 24, Color(0.28, 0.30, 0.33, 0.75), 2.4, true)
	# Inner dark groove.
	draw_colored_polygon(_half_disc_points(center, radius + 7.0, 40), Color(0.03, 0.03, 0.04))

	# --- Black matte dial face ---
	draw_colored_polygon(_half_disc_points(center, radius, 40), Color(0.042, 0.045, 0.050))
	# Soft inner glow near the top of the dial.
	draw_arc(center, radius * 0.72, PI * 1.12, PI * 1.45, 20, Color(1, 1, 1, 0.035), 8.0, true)

	# --- Red zone band 160-200 ---
	var rz0 := lerpf(start_angle, end_angle, RED_ZONE_START / MAX_KMH)
	draw_arc(center, radius - 5.5, rz0, end_angle - 0.02, 20, Color(0.82, 0.12, 0.13), 5.5, true)

	# --- Ticks ---
	var steps := int(MAX_KMH / MINOR_STEP)
	for i in steps + 1:
		var v := float(i * MINOR_STEP)
		var t := v / MAX_KMH
		var ang := lerpf(start_angle, end_angle, t)
		var dir := Vector2(cos(ang), sin(ang))
		var major := int(v) % MAJOR_STEP == 0
		var inner := center + dir * (radius - (14.0 if major else 8.0))
		var outer := center + dir * (radius - 1.5)
		draw_line(inner, outer, Color(0.95, 0.94, 0.90, 0.95 if major else 0.55), 3.0 if major else 1.5, true)
		if major:
			var label_r := radius - 30.0
			var lp := center + dir * label_r
			draw_string(_bold, Vector2(lp.x - 28.0, lp.y + 6.0), str(int(v)), HORIZONTAL_ALIGNMENT_CENTER, 56.0, 16, Color(0.95, 0.94, 0.90))

	# --- km/h label ---
	draw_string(_bold, Vector2(center.x - 60.0, center.y - 12.0), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, Color(0.95, 0.94, 0.90, 0.92))

	# --- Red needle ---
	var ratio := clampf(needle_kmh / MAX_KMH, 0.0, 1.0)
	var n_ang := lerpf(start_angle, end_angle, ratio)
	var n_dir := Vector2(cos(n_ang), sin(n_ang))
	var n_side := Vector2(-n_dir.y, n_dir.x)
	var tip := center + n_dir * (radius - 16.0)
	var tail := center - n_dir * 17.0
	var needle_pts := PackedVector2Array([
		tip,
		center + n_dir * 6.0 + n_side * 3.4,
		center + n_dir * 6.0 - n_side * 3.4,
	])
	draw_colored_polygon(PackedVector2Array([tip, center + n_side * 3.4, center - n_side * 3.4]), Color(0.0, 0.0, 0.0, 0.35))
	draw_colored_polygon(PackedVector2Array([tip, center + n_side * 3.0, tail - n_side * 1.6]), Color(0.86, 0.13, 0.14))
	draw_colored_polygon(PackedVector2Array([tip, center - n_side * 3.0, tail + n_side * 1.6]), Color(0.82, 0.11, 0.12))
	draw_colored_polygon(needle_pts, Color(0.90, 0.15, 0.15))
	# Needle highlight.
	draw_line(center + n_dir * 12.0, tip - n_dir * 4.0, Color(1.0, 0.45, 0.40, 0.55), 1.0, true)
	# Hub: chrome cap over the needle pivot.
	draw_circle(center, 11.0, Color(0.12, 0.13, 0.14))
	draw_circle(center, 9.0, Color(0.72, 0.75, 0.78))
	draw_circle(center, 5.0, Color(0.16, 0.17, 0.19))
	draw_circle(center + Vector2(-2.0, -2.0), 2.2, Color(0.95, 0.96, 0.97, 0.8))

	# --- Bottom chrome strip over the base ---
	draw_line(Vector2(center.x - radius * 0.82, center.y + 4.0), Vector2(center.x + radius * 0.82, center.y + 4.0), Color(0.90, 0.92, 0.94, 0.75), 2.0, true)
	draw_line(Vector2(center.x - radius * 0.82, center.y + 8.5), Vector2(center.x + radius * 0.82, center.y + 8.5), Color(0.05, 0.055, 0.06, 0.9), 1.4, true)


func _half_disc_points(center: Vector2, radius: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments + 1:
		var ang := lerpf(PI, TAU, float(i) / float(segments))
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	return pts
