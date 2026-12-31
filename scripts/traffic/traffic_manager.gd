class_name TrafficManager
extends Node3D

# Spawns and manages diverse Indian traffic (Cars, Trucks, Auto-Rickshaws, Buses)
# along the 3.6 km corridor, recycling vehicles ahead/behind the player to keep
# CPU/memory ultra-light for 60 FPS Android gameplay.

const OUTBOUND_COUNT: int = 8
const ONCOMING_COUNT: int = 6
const RESPAWN_BEHIND: float = 95.0
const RESPAWN_AHEAD: float = 290.0

var route: RouteData
var mats: PBRMaterialLibrary
var _vehicles: Array[TrafficVehicle] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(route_data: RouteData, material_lib: PBRMaterialLibrary) -> void:
	route = route_data
	mats = material_lib
	_rng.seed = 480098
	_spawn_initial_traffic()


func _spawn_initial_traffic() -> void:
	# Outbound traffic ahead of the player's starting terminal position (s = 36m)
	for i: int in range(OUTBOUND_COUNT):
		var start_s: float = 95.0 + float(i) * 42.0
		var vtype: TrafficMeshBuilder.VehicleType = _pick_type(i)
		var lane: float = RouteData.LANE_OUT_LEFT if (vtype == TrafficMeshBuilder.VehicleType.TRUCK or vtype == TrafficMeshBuilder.VehicleType.AUTO_RICKSHAW or i % 2 == 0) else RouteData.LANE_OUT_RIGHT
		var spd: float = _pick_speed_kmh(vtype)
		var v: TrafficVehicle = TrafficVehicle.new()
		v.name = "TrafficOut_%02d" % i
		add_child(v)
		v.setup(route, mats, vtype, i, start_s, 1.0, lane, spd)
		_vehicles.append(v)

	# Oncoming Indian traffic in opposite carriageway (-2.95, -6.2)
	for i: int in range(ONCOMING_COUNT):
		var start_s: float = 110.0 + float(i) * 58.0
		var vtype: TrafficMeshBuilder.VehicleType = _pick_type(i + 2)
		var lane: float = RouteData.LANE_IN_LEFT if (i % 2 == 0) else RouteData.LANE_IN_RIGHT
		var spd: float = _pick_speed_kmh(vtype)
		var v: TrafficVehicle = TrafficVehicle.new()
		v.name = "TrafficIn_%02d" % i
		add_child(v)
		v.setup(route, mats, vtype, i + 5, start_s, -1.0, lane, spd)
		_vehicles.append(v)


func _pick_type(idx: int) -> TrafficMeshBuilder.VehicleType:
	var roll: int = idx % 5
	match roll:
		0: return TrafficMeshBuilder.VehicleType.CAR
		1: return TrafficMeshBuilder.VehicleType.TRUCK
		2: return TrafficMeshBuilder.VehicleType.AUTO_RICKSHAW
		3: return TrafficMeshBuilder.VehicleType.CAR
		_: return TrafficMeshBuilder.VehicleType.BUS


func _pick_speed_kmh(vtype: TrafficMeshBuilder.VehicleType) -> float:
	match vtype:
		TrafficMeshBuilder.VehicleType.CAR:
			return _rng.randf_range(54.0, 74.0)
		TrafficMeshBuilder.VehicleType.TRUCK:
			return _rng.randf_range(34.0, 46.0)
		TrafficMeshBuilder.VehicleType.AUTO_RICKSHAW:
			return _rng.randf_range(26.0, 36.0)
		TrafficMeshBuilder.VehicleType.BUS:
			return _rng.randf_range(44.0, 58.0)
	return 45.0


func _process(_delta: float) -> void:
	if route == null or GameState.paused:
		return

	var ps: float = GameState.route_distance
	var mini_pts: Array[Vector3] = []

	for v: TrafficVehicle in _vehicles:
		if not is_instance_valid(v):
			continue
		if v.direction > 0.0:
			if v.s_pos < ps - RESPAWN_BEHIND or v.s_pos > RouteData.TOTAL_LENGTH - 30.0:
				var new_s: float = clampf(ps + _rng.randf_range(160.0, RESPAWN_AHEAD), 40.0, RouteData.TOTAL_LENGTH - 40.0)
				if new_s > ps + 60.0:
					v.s_pos = new_s
					v.current_speed_ms = v.cruise_speed_ms * 0.8
					v.target_lane_offset = v.base_lane_offset
					v.current_lane_offset = v.base_lane_offset
		else:
			if v.s_pos < ps - RESPAWN_BEHIND or v.s_pos < 20.0:
				var new_s: float = clampf(ps + _rng.randf_range(190.0, RESPAWN_AHEAD + 50.0), 80.0, RouteData.TOTAL_LENGTH - 20.0)
				v.s_pos = new_s
				v.current_speed_ms = v.cruise_speed_ms * 0.8

		mini_pts.append(v.global_position)

	GameState.traffic_positions = mini_pts
