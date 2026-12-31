class_name RouteData
extends RefCounted

# Parametric Indian Highway-to-Town Corridor (3.6 km)
# Coordinate frame at spline distance s:
#   +Z = forward direction of travel
#   +X = left side (Indian driving lane, shoulder, bus stops, dhaba, passenger door)
#   -X = right side (central median divider, driver side RHD)
#   +Y = up

const TOTAL_LENGTH: float = 3600.0
const CHUNK_LENGTH: float = 120.0
const NUM_CHUNKS: int = 30
const ROAD_WIDTH: float = 18.0
const HALF_ROAD: float = 9.0

# Lane centers (positive = left/outbound, negative = right/oncoming)
const LANE_OUT_LEFT: float = 6.2
const LANE_OUT_RIGHT: float = 2.95
const LANE_IN_RIGHT: float = -2.95
const LANE_IN_LEFT: float = -6.2

# Landmark distances along route
const TOLL_CENTER_S: float = 1400.0
const DHABA_CENTER_S: float = 1860.0

enum ZoneType { TERMINAL, HIGHWAY, TOLL, DHABA, TOWN, DEST_TERMINAL }

var speed_breaker_positions: PackedFloat32Array = PackedFloat32Array([
	1295.0, 1495.0, 2465.0, 2765.0, 3055.0, 3255.0
])

var stops: Array[Dictionary] = [
	{"name": "Jaipur ISBT Terminal", "s": 36.0, "offset": 6.6},
	{"name": "NH-48 Bypass Stop", "s": 950.0, "offset": 6.4},
	{"name": "Sharma Ji Dhaba Halt", "s": 1930.0, "offset": 6.6},
	{"name": "Town Bazaar Bus Stop", "s": 2850.0, "offset": 6.4},
	{"name": "Ajmer Gate Bus Stand", "s": 3450.0, "offset": 6.4},
]

# Active animated toll barriers (registered by LandmarkBuilder)
var active_toll_openness: float = 0.0
var toll_barrier_requested: bool = false


func get_zone(s: float) -> ZoneType:
	if s < 260.0:
		return ZoneType.TERMINAL
	if s < 1250.0:
		return ZoneType.HIGHWAY
	if s < 1550.0:
		return ZoneType.TOLL
	if s < 2400.0:
		return ZoneType.DHABA
	if s < 3300.0:
		return ZoneType.TOWN
	return ZoneType.DEST_TERMINAL


func get_road_x(s: float) -> float:
	# Gentle realistic highway sweeping curves, flattened smoothly near terminal/toll/town
	var flat_start: float = clampf((s - 180.0) / 220.0, 0.0, 1.0)
	var flat_end: float = clampf((3400.0 - s) / 220.0, 0.0, 1.0)
	var flat_toll: float = clampf(absf(s - TOLL_CENTER_S) / 200.0, 0.25, 1.0)
	var env: float = flat_start * flat_end * flat_toll
	return (sin(s * 0.0024) * 58.0 + sin(s * 0.0052 + 1.1) * 18.0) * env


func get_road_y(s: float) -> float:
	# Subtle undulating Indian plateau hills, flattened at terminal/toll/stops
	var flat_start: float = clampf((s - 220.0) / 240.0, 0.0, 1.0)
	var flat_end: float = clampf((3360.0 - s) / 220.0, 0.0, 1.0)
	var flat_toll: float = clampf(absf(s - TOLL_CENTER_S) / 180.0, 0.0, 1.0)
	var flat_dhaba: float = clampf(absf(s - DHABA_CENTER_S) / 140.0, 0.15, 1.0)
	var env: float = flat_start * flat_end * flat_toll * flat_dhaba
	return (sin(s * 0.0034) * 4.2 + sin(s * 0.0078 + 0.6) * 1.4) * env


func get_point(s: float) -> Vector3:
	var cs: float = clampf(s, -60.0, TOTAL_LENGTH + 60.0)
	return Vector3(get_road_x(cs), get_road_y(cs), cs)


func get_forward(s: float) -> Vector3:
	var p0: Vector3 = get_point(s - 1.5)
	var p1: Vector3 = get_point(s + 1.5)
	return (p1 - p0).normalized()


func get_left(s: float) -> Vector3:
	var fwd: Vector3 = get_forward(s)
	return Vector3.UP.cross(fwd).normalized()


func get_flat_basis(s: float) -> Basis:
	var fwd_3d: Vector3 = get_forward(s)
	var fwd: Vector3 = Vector3(fwd_3d.x, 0.0, fwd_3d.z).normalized()
	var left: Vector3 = Vector3.UP.cross(fwd).normalized()
	return Basis(left, Vector3.UP, fwd)


func get_road_basis(s: float) -> Basis:
	var fwd: Vector3 = get_forward(s)
	var left: Vector3 = Vector3.UP.cross(fwd).normalized()
	var up: Vector3 = fwd.cross(left).normalized()
	return Basis(left, up, fwd)


func get_transform(s: float, lane_offset: float = 0.0, y_offset: float = 0.0, slope_aligned: bool = false) -> Transform3D:
	var p: Vector3 = get_point(s)
	var b: Basis = get_road_basis(s) if slope_aligned else get_flat_basis(s)
	var world_pos: Vector3 = p + b.x * lane_offset + Vector3.UP * y_offset
	return Transform3D(b, world_pos)


func estimate_s_near(world_pos: Vector3, hint_s: float = -1.0) -> float:
	# Fast local refinement around hint_s or direct z clamp
	var best_s: float = clampf(world_pos.z, 0.0, TOTAL_LENGTH)
	if hint_s >= 0.0:
		best_s = clampf(hint_s, 0.0, TOTAL_LENGTH)
	for _i: int in range(3):
		var p: Vector3 = get_point(best_s)
		var fwd: Vector3 = get_forward(best_s)
		var delta_s: float = (world_pos - p).dot(fwd)
		best_s = clampf(best_s + delta_s, 0.0, TOTAL_LENGTH)
	return best_s


func is_near_speed_breaker(s: float, radius: float = 16.0) -> bool:
	for i: int in range(speed_breaker_positions.size()):
		if absf(s - speed_breaker_positions[i]) <= radius:
			return true
	return false


func get_chunk_index(s: float) -> int:
	return clampi(int(floor(s / CHUNK_LENGTH)), 0, NUM_CHUNKS - 1)


func get_minimap_polyline(samples: int = 80) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(samples)
	for i: int in range(samples):
		var s: float = (float(i) / float(samples - 1)) * TOTAL_LENGTH
		var p: Vector3 = get_point(s)
		pts[i] = Vector2(p.x, p.z)
	return pts
