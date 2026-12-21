class_name ClassicButton
extends BaseButton
## One mechanical-looking classic car switch: chrome bezel, dark charcoal
## face, subtle red accent and a hand-drawn icon. It is a real BaseButton so
## each switch receives its own touch pointer and works with multitouch.

enum Icon { NONE, PAUSE, CAMERA, LIGHTS, HORN, HANDBRAKE, ARROW_LEFT, ARROW_RIGHT, BRAKE, GAS }

const COL_WHITE := Color(0.95, 0.93, 0.88)
const COL_RED := Color(0.80, 0.13, 0.14)

var icon_kind: Icon = Icon.NONE
var caption := ""
var compact := false        # icon only (top buttons)
var danger_face := false    # red face (handbrake)
var corner_radius := 16
var _held := false
## 0 = released, 1 = fully pressed. Eased every frame for a smooth press.
var _press := 0.0

static var _bold: Font = null


func _init(p_icon: Icon = Icon.NONE, p_caption := "", p_size := Vector2(92.0, 86.0), p_compact := false, p_danger := false) -> void:
	icon_kind = p_icon
	caption = p_caption
	custom_minimum_size = p_size
	size = p_size
	compact = p_compact
	danger_face = p_danger
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	pivot_offset = size * 0.5
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	toggled.connect(_on_toggled)
	button_up.connect(queue_redraw)
	button_down.connect(queue_redraw)


## Smooth pressed / released animation: the button sinks slightly and shrinks
## a little, then springs back when the finger or mouse is released.
func _process(delta: float) -> void:
	var target := 1.0 if (_held and not disabled) else 0.0
	if absf(_press - target) < 0.002:
		if _press != target:
			_press = target
			scale = Vector2.ONE * (1.0 - 0.035 * _press)
			queue_redraw()
		return
	_press = lerpf(_press, target, 1.0 - exp(-22.0 * delta))
	scale = Vector2.ONE * (1.0 - 0.035 * _press)
	queue_redraw()


func _on_down() -> void:
	_held = true
	queue_redraw()


func _on_up() -> void:
	_held = false
	queue_redraw()


func _on_toggled(_on: bool) -> void:
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _held:
			_held = false
			queue_redraw()


static func bold_font() -> Font:
	if _bold == null:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = 0.85
		_bold = fv
	return _bold


static func make_box(bg: Color, radius: int, border: Color, border_w: int, shadow := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(maxi(radius, 0))
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.anti_aliasing = true
	if shadow:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb.shadow_size = 7
		sb.shadow_offset = Vector2(0.0, 3.0)
	return sb


func _draw() -> void:
	var w := size.x
	var h := size.y
	var rad := corner_radius
	var on := toggle_mode and button_pressed
	if disabled:
		modulate = Color(1, 1, 1, 0.45)
	else:
		modulate = Color(1, 1, 1, 1)

	# Drop shadow.
	draw_style_box(make_box(Color(0, 0, 0, 0), rad + 2, Color(0, 0, 0, 0), 0, true), Rect2(1.0, 1.0, w - 2.0, h - 2.0))
	# Dark outer rim.
	draw_style_box(make_box(Color(0.10, 0.11, 0.12), rad, Color(0.03, 0.03, 0.04), 1), Rect2(0.0, 0.0, w, h))
	# Polished chrome ring.
	draw_style_box(make_box(Color(0.74, 0.77, 0.80), rad - 2, Color(0.96, 0.97, 0.98), 1), Rect2(2.0, 2.0, w - 4.0, h - 4.0))
	# Brushed chrome texture: fine horizontal polish lines on the bezel.
	for i in 5:
		var ly := 4.0 + float(i) * ((h - 8.0) / 4.0)
		var alpha := 0.10 + 0.06 * float(i % 2)
		draw_line(Vector2(rad * 0.8, ly), Vector2(w - rad * 0.8, ly), Color(1, 1, 1, alpha), 1.0, true)
	# Inner groove.
	draw_style_box(make_box(Color(0.02, 0.02, 0.03), rad - 4, Color(0.30, 0.32, 0.34), 1), Rect2(5.0, 5.0, w - 10.0, h - 10.0))

	# The face and icon sink a little when the button is pressed.
	draw_set_transform(Vector2(0.0, 2.0 * _press), 0.0, Vector2.ONE)
	# Face: matte charcoal or deep red for the handbrake / active switch.
	var face_col := Color(0.085, 0.09, 0.10)
	if danger_face or on:
		face_col = Color(0.30, 0.055, 0.065)
	if _press > 0.0:
		face_col = face_col.darkened(0.28 * _press)
	draw_style_box(make_box(face_col, rad - 6, Color(1, 1, 1, 0.07), 1), Rect2(8.0, 8.0, w - 16.0, h - 16.0))
	# Top light reflection and red accent hairline.
	draw_line(Vector2(14.0, 10.5), Vector2(w - 14.0, 10.5), Color(1, 1, 1, 0.10), 1.0, true)
	draw_line(Vector2(16.0, h - 11.0), Vector2(w - 16.0, h - 11.0), Color(COL_RED.r, COL_RED.g, COL_RED.b, 0.85 if (danger_face or on) else 0.55), 1.6, true)
	# Four small chrome rivets give the face a mechanical, classic look.
	for rx in [13.0, w - 13.0]:
		for ry in [13.0, h - 13.0]:
			draw_circle(Vector2(rx, ry + 1.0), 2.2, Color(0.0, 0.0, 0.0, 0.55))
			draw_circle(Vector2(rx, ry), 2.0, Color(0.62, 0.65, 0.69))
			draw_circle(Vector2(rx - 0.6, ry - 0.6), 0.8, Color(0.95, 0.96, 0.98))
	# Active switch: thin red glow ring around the face.
	if on and not danger_face:
		draw_style_box(make_box(Color(0, 0, 0, 0), rad - 6, Color(0.86, 0.18, 0.16, 0.75), 2), Rect2(8.5, 8.5, w - 17.0, h - 17.0))

	var ink := COL_WHITE.lerp(Color(0.80, 0.78, 0.74), _press)
	var face_rect := Rect2(8.0, 8.0, w - 16.0, h - 16.0)
	var icon_rect := face_rect
	if not compact and not caption.is_empty():
		icon_rect = Rect2(face_rect.position, Vector2(face_rect.size.x, face_rect.size.y - 24.0))
	_draw_icon(icon_rect, ink)

	if not compact and not caption.is_empty():
		var font := bold_font()
		var fs := clampi(int(w * 0.125), 10, 17)
		draw_string(font, Vector2(6.0, h - 13.0), caption, HORIZONTAL_ALIGNMENT_CENTER, w - 12.0, fs, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_icon(rect: Rect2, ink: Color) -> void:
	var c := rect.position + rect.size * 0.5
	var s := minf(rect.size.x, rect.size.y) * 0.5 * 0.62
	match icon_kind:
		Icon.PAUSE:
			draw_style_box(make_box(ink, 2, Color(0, 0, 0, 0), 0), Rect2(c.x - s * 0.62, c.y - s * 0.72, s * 0.42, s * 1.44))
			draw_style_box(make_box(ink, 2, Color(0, 0, 0, 0), 0), Rect2(c.x + s * 0.20, c.y - s * 0.72, s * 0.42, s * 1.44))
		Icon.CAMERA:
			# Body with a small viewfinder bump.
			draw_style_box(make_box(ink, 4, Color(0, 0, 0, 0), 0), Rect2(c.x - s * 0.92, c.y - s * 0.50, s * 1.84, s * 1.16))
			draw_style_box(make_box(ink, 2, Color(0, 0, 0, 0), 0), Rect2(c.x - s * 0.38, c.y - s * 0.70, s * 0.66, s * 0.26))
			# Lens.
			draw_circle(c + Vector2(0.0, s * 0.08), s * 0.34, Color(0.09, 0.10, 0.11))
			draw_arc(c + Vector2(0.0, s * 0.08), s * 0.34, 0.0, TAU, 24, ink, 2.2, true)
			draw_circle(c + Vector2(0.0, s * 0.08), s * 0.12, ink)
		Icon.LIGHTS:
			# Classic headlamp: D-shaped lens with four beam lines.
			var lens_c := Vector2(c.x + s * 0.05, c.y)
			var lr := s * 0.62
			draw_arc(lens_c, lr, -PI * 0.5, PI * 0.5, 20, ink, 2.8, true)
			draw_line(lens_c + Vector2(0.0, -lr), lens_c + Vector2(0.0, lr), ink, 2.8, true)
			for i in 4:
				var y := c.y + (float(i) - 1.5) * s * 0.32
				draw_line(Vector2(c.x - s * 0.95, y), Vector2(lens_c.x - lr * 0.45, y), ink, 2.4, true)
		Icon.HORN:
			# Trumpet horn with flared bell.
			var pts := PackedVector2Array([
				Vector2(c.x - s * 0.95, c.y - s * 0.16),
				Vector2(c.x - s * 0.30, c.y - s * 0.16),
				Vector2(c.x + s * 0.22, c.y - s * 0.62),
				Vector2(c.x + s * 0.92, c.y - s * 0.72),
				Vector2(c.x + s * 0.92, c.y + s * 0.72),
				Vector2(c.x + s * 0.22, c.y + s * 0.62),
				Vector2(c.x - s * 0.30, c.y + s * 0.16),
				Vector2(c.x - s * 0.95, c.y + s * 0.16),
			])
			draw_colored_polygon(pts, ink)
			draw_line(Vector2(c.x + s * 0.30, c.y - s * 0.34), Vector2(c.x + s * 0.30, c.y + s * 0.34), Color(0.09, 0.10, 0.11), 2.0, true)
			draw_line(Vector2(c.x - s * 0.56, c.y - s * 0.16), Vector2(c.x - s * 0.56, c.y + s * 0.16), Color(0.09, 0.10, 0.11), 2.0, true)
		Icon.HANDBRAKE:
			# ((P)) parking-brake symbol.
			draw_arc(c, s * 0.56, 0.0, TAU, 28, ink, 2.6, true)
			var font := bold_font()
			draw_string(font, Vector2(c.x - s * 0.56, c.y + s * 0.38), "P", HORIZONTAL_ALIGNMENT_CENTER, s * 1.12, int(s * 1.12), ink)
			draw_arc(c, s * 0.84, deg_to_rad(-38.0), deg_to_rad(38.0), 10, ink, 2.2, true)
			draw_arc(c, s * 0.84, deg_to_rad(142.0), deg_to_rad(218.0), 10, ink, 2.2, true)
		Icon.ARROW_LEFT:
			_draw_arrow(c, s, ink, -1.0)
		Icon.ARROW_RIGHT:
			_draw_arrow(c, s, ink, 1.0)
		Icon.BRAKE:
			_draw_pedal(c, s * 1.05, ink, false)
		Icon.GAS:
			_draw_pedal(c, s * 1.05, ink, true)


func _draw_arrow(c: Vector2, s: float, ink: Color, dir: float) -> void:
	var pts := PackedVector2Array([
		c + Vector2(dir * s * 1.05, 0.0),
		c + Vector2(dir * s * 0.28, -s * 0.66),
		c + Vector2(dir * s * 0.28, -s * 0.27),
		c + Vector2(-dir * s * 1.05, -s * 0.27),
		c + Vector2(-dir * s * 1.05, s * 0.27),
		c + Vector2(dir * s * 0.28, s * 0.27),
		c + Vector2(dir * s * 0.28, s * 0.66),
	])
	draw_colored_polygon(pts, ink)


func _draw_pedal(c: Vector2, s: float, ink: Color, vertical: bool) -> void:
	# Brushed metal pedal with dark rubber slots.
	var w := s * 1.34 if not vertical else s * 1.12
	var h := s * 1.80 if not vertical else s * 2.05
	draw_style_box(make_box(Color(0.46, 0.49, 0.53), 6, Color(0.88, 0.90, 0.92, 0.9), 2, true), Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h))
	draw_line(Vector2(c.x - w * 0.5 + 8.0, c.y - h * 0.5 + 5.0), Vector2(c.x + w * 0.5 - 8.0, c.y - h * 0.5 + 5.0), Color(1, 1, 1, 0.35), 1.6, true)
	var slot_col := Color(0.045, 0.05, 0.055)
	if vertical:
		for i in 4:
			var x := c.x + (float(i) - 1.5) * w * 0.21
			draw_style_box(make_box(slot_col, 3, Color(0, 0, 0, 0), 0), Rect2(x - w * 0.055, c.y - h * 0.43, w * 0.11, h * 0.80))
	else:
		for i in 4:
			var y := c.y + (float(i) - 1.5) * h * 0.20
			draw_style_box(make_box(slot_col, 3, Color(0, 0, 0, 0), 0), Rect2(c.x - w * 0.40, y - h * 0.055, w * 0.80, h * 0.10))
	# Tiny red thread on the pedal edge.
	draw_line(Vector2(c.x - w * 0.5 + 6.0, c.y + h * 0.5 - 4.0), Vector2(c.x + w * 0.5 - 6.0, c.y + h * 0.5 - 4.0), Color(COL_RED.r, COL_RED.g, COL_RED.b, 0.8), 1.4, true)
