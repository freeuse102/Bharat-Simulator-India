class_name SteeringWheelControl
extends Control

# Tactile multi-touch steering wheel control with smooth auto-center spring return.
# Positive steer_value = steer LEFT (+X in our Indian road basis).

var steer_value: float = 0.0
var _angle_rad: float = 0.0
var _dragging: bool = false
var _touch_index: int = -1
var _last_pointer_angle: float = 0.0
const MAX_WHEEL_ANGLE: float = 2.25 # ~129 degrees each way


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(180.0, 180.0)


func _gui_input(event: InputEvent) -> void:
	var center: Vector2 = size * 0.5
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and not _dragging:
			_dragging = true
			_touch_index = st.index
			_last_pointer_angle = (st.position - center).angle()
			accept_event()
		elif not st.pressed and st.index == _touch_index:
			_dragging = false
			_touch_index = -1
			accept_event()
	elif event is InputEventScreenDrag and _dragging:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _touch_index:
			var cur_a: float = (sd.position - center).angle()
			var diff: float = wrapf(cur_a - _last_pointer_angle, -PI, PI)
			_last_pointer_angle = cur_a
			# Counter-clockwise drag (negative angle) steers LEFT (+steer_value)
			_angle_rad = clampf(_angle_rad + diff, -MAX_WHEEL_ANGLE, MAX_WHEEL_ANGLE)
			steer_value = clampf(-_angle_rad / MAX_WHEEL_ANGLE, -1.0, 1.0)
			queue_redraw()
			accept_event()


func _process(delta: float) -> void:
	if not _dragging and absf(_angle_rad) > 0.004:
		_angle_rad = lerpf(_angle_rad, 0.0, clampf(delta * 6.8, 0.0, 1.0))
		steer_value = clampf(-_angle_rad / MAX_WHEEL_ANGLE, -1.0, 1.0)
		queue_redraw()
	elif not _dragging and absf(_angle_rad) <= 0.004:
		_angle_rad = 0.0
		steer_value = 0.0


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.44

	# Subtle translucent backing ring for glassmorphic contrast
	draw_circle(center, radius + 10.0, Color(0.05, 0.07, 0.10, 0.34))
	draw_arc(center, radius + 10.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.16), 1.5, true)

	draw_set_transform(center, _angle_rad, Vector2.ONE)

	# Outer leather rim shadow & base
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.04, 0.04, 0.05, 0.90), 22.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.18, 0.20, 0.24, 0.96), 17.0, true)
	# Subtle metallic rim sheen
	draw_arc(Vector2.ZERO, radius - 3.0, -PI * 0.85, -PI * 0.15, 24, Color(0.75, 0.80, 0.86, 0.32), 2.5, true)

	# Authentic top center saffron alignment band
	draw_arc(Vector2.ZERO, radius, -PI * 0.56, -PI * 0.44, 12, Color(0.98, 0.54, 0.10, 0.95), 16.0, true)

	# 3 brushed metallic spokes
	var spoke_col: Color = Color(0.32, 0.35, 0.40, 0.95)
	draw_line(Vector2(-radius + 8.0, 4.0), Vector2(radius - 8.0, 4.0), spoke_col, 14.0, true)
	draw_line(Vector2(0.0, 6.0), Vector2(0.0, radius - 8.0), spoke_col, 15.0, true)
	draw_line(Vector2(-radius + 14.0, 2.0), Vector2(radius - 14.0, 2.0), Color(0.68, 0.72, 0.78, 0.45), 3.0, true)

	# Center horn pad
	draw_circle(Vector2.ZERO, radius * 0.30, Color(0.11, 0.12, 0.15, 0.98))
	draw_arc(Vector2.ZERO, radius * 0.30, 0.0, TAU, 28, Color(0.96, 0.62, 0.18, 0.78), 2.4, true)
	draw_circle(Vector2.ZERO, radius * 0.11, Color(0.96, 0.55, 0.12, 0.85))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
