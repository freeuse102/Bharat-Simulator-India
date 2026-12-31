class_name MiniMapControl
extends Control

# Compact live route mini-map showing curved NH-48 corridor, bus stop pins,
# nearby traffic blips, and oriented player bus chevron.

var route: RouteData
var _poly: PackedVector2Array = PackedVector2Array()
const VIEW_RANGE: float = 280.0


func setup(route_data: RouteData) -> void:
	route = route_data
	_poly = route.get_minimap_polyline(96)
	custom_minimum_size = Vector2(146.0, 128.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var center: Vector2 = Vector2(w * 0.5, h * 0.62)

	# Glassmorphic dark translucent background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.12, 0.66), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.18), false, 1.5)

	if route == null or _poly.size() < 2:
		return

	var bp: Vector2 = Vector2(GameState.bus_position.x, GameState.bus_position.z)
	var bf: Vector2 = Vector2(GameState.bus_forward.x, GameState.bus_forward.z).normalized()
	if bf.length_squared() < 0.01:
		bf = Vector2(0.0, 1.0)
	# Transform world (dx, dz) into screen space where bus forward points UP (-Y)
	var scale_px: float = minf(w, h) / (VIEW_RANGE * 1.15)
	var right_2d: Vector2 = Vector2(-bf.y, bf.x) # perpendicular right (matching -X when bf=(0,1))

	# Draw route spline polyline
	var prev_pt: Vector2 = Vector2.ZERO
	var has_prev: bool = false
	for p: Vector2 in _poly:
		var rel: Vector2 = p - bp
		if rel.length() > VIEW_RANGE * 1.8:
			has_prev = false
			continue
		var sp: Vector2 = center + Vector2(rel.dot(right_2d), -rel.dot(bf)) * scale_px
		if has_prev:
			draw_line(prev_pt, sp, Color(0.32, 0.38, 0.44, 0.85), 9.0, true)
			draw_line(prev_pt, sp, Color(0.95, 0.72, 0.24, 0.85), 1.6, true)
		prev_pt = sp
		has_prev = true

	# Draw bus stops
	for i: int in range(route.stops.size()):
		var st: Dictionary = route.stops[i]
		var st_p3: Vector3 = route.get_point(float(st["s"]))
		var rel: Vector2 = Vector2(st_p3.x, st_p3.z) - bp
		if rel.length() <= VIEW_RANGE:
			var sp: Vector2 = center + Vector2(rel.dot(right_2d), -rel.dot(bf)) * scale_px
			var col: Color = Color(0.20, 0.92, 0.48, 0.95) if i >= GameState.next_stop_index else Color(0.55, 0.60, 0.65, 0.7)
			draw_circle(sp, 5.0, col)
			draw_arc(sp, 5.0, 0.0, TAU, 12, Color.WHITE, 1.2, true)

	# Draw nearby AI traffic blips
	for tp3: Vector3 in GameState.traffic_positions:
		var rel: Vector2 = Vector2(tp3.x, tp3.z) - bp
		if rel.length() <= VIEW_RANGE * 0.9:
			var sp: Vector2 = center + Vector2(rel.dot(right_2d), -rel.dot(bf)) * scale_px
			if Rect2(Vector2(4, 4), size - Vector2(8, 8)).has_point(sp):
				draw_circle(sp, 3.2, Color(1.0, 0.42, 0.20, 0.92))

	# Draw player bus directional chevron at center
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -9.0),
		center + Vector2(-6.5, 6.0),
		center + Vector2(0.0, 3.0),
		center + Vector2(6.5, 6.0),
	])
	draw_colored_polygon(pts, Color(0.98, 0.60, 0.12, 1.0))
	draw_polyline(pts, Color.WHITE, 1.2, true)
