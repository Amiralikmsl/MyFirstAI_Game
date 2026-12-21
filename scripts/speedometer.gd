class_name Speedometer
extends Control
## Custom-drawn analogue speedometer with a needle, tick marks, digital
## speed readout and gear indicator. Redrawn only when a displayed value
## changes, so it costs almost nothing per frame.

var kmh := 0.0
var max_kmh := 260.0
var rpm_ratio := 0.0
var gear := 1

var _last_kmh := -1
var _last_gear := -1


func _ready() -> void:
	custom_minimum_size = Vector2(250.0, 196.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(p_kmh: float, p_rpm_ratio: float, p_gear: int) -> void:
	kmh = maxf(0.0, p_kmh)
	rpm_ratio = clampf(p_rpm_ratio, 0.0, 1.0)
	gear = p_gear
	var rounded := int(round(kmh))
	if rounded != _last_kmh or gear != _last_gear:
		_last_kmh = rounded
		_last_gear = gear
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var center := Vector2(size.x * 0.5, size.y * 0.47)
	var radius := minf(size.x, size.y) * 0.43
	var start_angle := deg_to_rad(145.0)
	var end_angle := deg_to_rad(395.0)
	# Back plate.
	draw_circle(center, radius + 12.0, Color(0.04, 0.06, 0.1, 0.62))
	draw_arc(center, radius + 8.0, 0.0, TAU, 48, Color(1, 1, 1, 0.22), 2.0, true)
	# Speed arc background.
	draw_arc(center, radius, start_angle, end_angle, 48, Color(1, 1, 1, 0.16), 9.0, true)
	# Colored progress arc.
	var ratio := clampf(kmh / max_kmh, 0.0, 1.0)
	if ratio > 0.001:
		var col := Color(0.35, 0.9, 0.75).lerp(Color(1.0, 0.82, 0.25), clampf(ratio * 1.4, 0.0, 1.0))
		if ratio > 0.72:
			col = Color(1.0, 0.82, 0.25).lerp(Color(1.0, 0.32, 0.25), clampf((ratio - 0.72) / 0.28, 0.0, 1.0))
		draw_arc(center, radius, start_angle, lerpf(start_angle, end_angle, ratio), 36, col, 9.0, true)
	# Ticks and labels.
	for v in range(0, int(max_kmh) + 1, 20):
		var t := float(v) / max_kmh
		var ang := lerpf(start_angle, end_angle, t)
		var dir := Vector2(cos(ang), sin(ang))
		var major := v % 40 == 0
		var inner := center + dir * (radius - (14.0 if major else 9.0))
		var outer := center + dir * (radius - 1.0)
		draw_line(inner, outer, Color(1, 1, 1, 0.85 if major else 0.45), 2.2 if major else 1.2, true)
		if major:
			var label_pos := center + dir * (radius - 30.0)
			draw_string(font, label_pos + Vector2(-20.0, 5.0), str(v), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 11, Color(0.92, 0.95, 1.0, 0.85))
	# Needle.
	var needle_ang := lerpf(start_angle, end_angle, ratio)
	var needle_dir := Vector2(cos(needle_ang), sin(needle_ang))
	draw_line(center + needle_dir * (radius * 0.14), center + needle_dir * (radius - 20.0), Color(1.0, 0.32, 0.24), 3.5, true)
	draw_circle(center, 6.0, Color(0.92, 0.94, 0.98))
	draw_circle(center, 3.0, Color(0.2, 0.22, 0.28))
	# Digital readout and gear.
	var speed_text := "%d km/h" % int(round(kmh))
	draw_string(font, Vector2(0.0, size.y - 18.0), speed_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color.WHITE)
	draw_string(font, Vector2(0.0, size.y - 1.0), "GEAR %d" % gear, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0.82, 0.88, 0.98, 0.9))
	# RPM bar along the bottom of the gauge.
	var rpm_y := size.y - 40.0
	var bar_w := radius * 1.5
	var bar_x := center.x - bar_w * 0.5
	draw_rect(Rect2(bar_x, rpm_y, bar_w, 6.0), Color(1, 1, 1, 0.14))
	var rpm_col := Color(0.45, 0.85, 0.6).lerp(Color(1.0, 0.35, 0.25), rpm_ratio)
	draw_rect(Rect2(bar_x, rpm_y, bar_w * clampf(rpm_ratio, 0.0, 1.0), 6.0), rpm_col)
