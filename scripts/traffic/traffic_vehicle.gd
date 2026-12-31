class_name TrafficVehicle
extends CharacterBody3D

# Intelligent Indian Traffic AI with waypoint spline following, multi-sensor
# RayCast3D collision avoidance, dynamic overtaking/lane-changing,
# horn yield reaction, toll barrier compliance, and speed-breaker slowdown.

var route: RouteData
var vtype: TrafficMeshBuilder.VehicleType = TrafficMeshBuilder.VehicleType.CAR
var direction: float = 1.0 # +1.0 = outbound (same as player), -1.0 = oncoming
var s_pos: float = 0.0
var base_lane_offset: float = RouteData.LANE_OUT_LEFT
var current_lane_offset: float = RouteData.LANE_OUT_LEFT
var target_lane_offset: float = RouteData.LANE_OUT_LEFT
var cruise_speed_ms: float = 14.0
var current_speed_ms: float = 10.0
var dims: Vector3 = Vector3(2.0, 1.6, 4.5)

var _yield_timer: float = 0.0
var _overtake_cooldown: float = 0.0
var _ray_front: RayCast3D
var _ray_fl: RayCast3D
var _ray_fr: RayCast3D
var _ray_side_l: RayCast3D
var _ray_side_r: RayCast3D
var _toll_wait_timer: float = 0.0


func setup(
	route_data: RouteData,
	mats: PBRMaterialLibrary,
	vehicle_type: TrafficMeshBuilder.VehicleType,
	variant: int,
	start_s: float,
	dir: float,
	lane_offset: float,
	cruise_kmh: float
) -> void:
	route = route_data
	vtype = vehicle_type
	direction = dir
	s_pos = start_s
	base_lane_offset = lane_offset
	current_lane_offset = lane_offset
	target_lane_offset = lane_offset
	cruise_speed_ms = cruise_kmh / 3.6
	current_speed_ms = cruise_speed_ms * 0.7
	dims = TrafficMeshBuilder.get_vehicle_dims(vtype)

	collision_layer = 4 # TrafficAI
	collision_mask = 1 | 2 | 4 # Environment | PlayerBus | TrafficAI

	# Physics collider
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(dims.x * 0.94, dims.y * 0.85, dims.z * 0.94)
	cs.shape = shape
	cs.position = Vector3(0.0, dims.y * 0.45, 0.0)
	add_child(cs)

	# Visual procedural or custom .glb mesh
	var mesh_root: Node3D = TrafficMeshBuilder.build_vehicle_mesh(vtype, mats, variant)
	add_child(mesh_root)

	_build_sensors()
	_snap_to_spline()
	GameState.horn_triggered.connect(_on_horn_triggered)


func _build_sensors() -> void:
	var sensor_y: float = clampf(dims.y * 0.55, 0.85, 1.4)
	var front_z: float = dims.z * 0.5 + 0.15
	var detect_mask: int = 2 | 4 | 8 # PlayerBus | TrafficAI | TollBarrier

	_ray_front = _make_ray(Vector3(0.0, sensor_y, front_z), Vector3(0.0, 0.0, 24.0), detect_mask)
	_ray_fl = _make_ray(Vector3(dims.x * 0.42, sensor_y, front_z), Vector3(1.6, 0.0, 18.0), detect_mask)
	_ray_fr = _make_ray(Vector3(-dims.x * 0.42, sensor_y, front_z), Vector3(-1.6, 0.0, 18.0), detect_mask)
	_ray_side_l = _make_ray(Vector3(dims.x * 0.5, sensor_y, 0.0), Vector3(3.4, 0.0, 0.0), 2 | 4)
	_ray_side_r = _make_ray(Vector3(-dims.x * 0.5, sensor_y, 0.0), Vector3(-3.4, 0.0, 0.0), 2 | 4)


func _make_ray(origin: Vector3, target: Vector3, mask: int) -> RayCast3D:
	var r: RayCast3D = RayCast3D.new()
	r.position = origin
	r.target_position = target
	r.collision_mask = mask
	r.collide_with_areas = false
	r.collide_with_bodies = true
	r.add_exception(self)
	add_child(r)
	return r


func _on_horn_triggered(horn_pos: Vector3) -> void:
	if direction < 0.0:
		return
	var to_me: Vector3 = global_position - horn_pos
	var dist: float = to_me.length()
	if dist < 44.0 and to_me.dot(GameState.bus_forward) > -2.0:
		# Indian highway courtesy: slightly yield left toward shoulder!
		_yield_timer = 4.2


func _snap_to_spline() -> void:
	var xf: Transform3D = route.get_transform(s_pos, current_lane_offset, 0.04, true)
	if direction < 0.0:
		xf.basis = xf.basis.rotated(xf.basis.y, PI)
	global_transform = xf


func _physics_process(delta: float) -> void:
	if route == null or GameState.paused:
		return

	_overtake_cooldown = maxf(0.0, _overtake_cooldown - delta)
	_yield_timer = maxf(0.0, _yield_timer - delta)

	var desired_speed: float = cruise_speed_ms

	# Slow down for Indian Town zone
	var zone: RouteData.ZoneType = route.get_zone(s_pos)
	if zone == RouteData.ZoneType.TOWN:
		desired_speed = minf(desired_speed, 38.0 / 3.6)

	# Slow down near speed breakers
	if route.is_near_speed_breaker(s_pos, 18.0):
		desired_speed = minf(desired_speed, 22.0 / 3.6)

	# Toll Plaza speed compliance
	var dist_toll: float = absf(s_pos - RouteData.TOLL_CENTER_S)
	if dist_toll < 32.0:
		desired_speed = minf(desired_speed, 20.0 / 3.6)
		if absf(s_pos - (RouteData.TOLL_CENTER_S - 6.0 * direction)) < 5.0:
			_toll_wait_timer += delta
			if _toll_wait_timer < 1.3:
				desired_speed = 0.0
		else:
			_toll_wait_timer = 0.0
	else:
		_toll_wait_timer = 0.0

	# Multi-sensor collision avoidance
	var blocked_dist: float = 999.0
	for r: RayCast3D in [_ray_front, _ray_fl, _ray_fr]:
		if r != null and r.is_colliding():
			var hit_pt: Vector3 = r.get_collision_point()
			var d: float = r.global_position.distance_to(hit_pt)
			if d < blocked_dist:
				blocked_dist = d

	var safe_stop_dist: float = 7.5 + (dims.z * 0.25)
	if blocked_dist < 22.0:
		var t: float = clampf((blocked_dist - safe_stop_dist) / (22.0 - safe_stop_dist), 0.0, 1.0)
		desired_speed = minf(desired_speed, cruise_speed_ms * t * 0.85)
		if blocked_dist <= safe_stop_dist:
			desired_speed = 0.0

		# Try dynamic overtaking into adjacent lane if clear
		if _overtake_cooldown <= 0.0 and blocked_dist < 16.0 and blocked_dist > 4.5 and zone != RouteData.ZoneType.TOLL:
			_try_lane_change()

	# Horn yield shift toward left shoulder
	if _yield_timer > 0.0 and direction > 0.0 and zone != RouteData.ZoneType.TOLL:
		target_lane_offset = clampf(base_lane_offset + 1.25, 2.8, 7.6)
	elif _overtake_cooldown < 1.5 and _yield_timer <= 0.0:
		# Gently return to preferred lane when clear
		target_lane_offset = base_lane_offset

	# Smooth acceleration / braking
	var accel_rate: float = 2.6 if desired_speed > current_speed_ms else 6.8
	current_speed_ms = move_toward(current_speed_ms, desired_speed, accel_rate * delta)

	# Advance along spline & smoothly change lateral offset
	s_pos += current_speed_ms * direction * delta
	current_lane_offset = lerpf(current_lane_offset, target_lane_offset, clampf(delta * 2.2, 0.0, 1.0))

	_snap_to_spline()


func _try_lane_change() -> void:
	if direction > 0.0:
		# Outbound lanes: +6.2 (left/slow), +2.95 (right/fast)
		if absf(target_lane_offset - RouteData.LANE_OUT_LEFT) < 1.2:
			if _ray_side_r != null and not _ray_side_r.is_colliding():
				target_lane_offset = RouteData.LANE_OUT_RIGHT
				_overtake_cooldown = 4.5
		else:
			if _ray_side_l != null and not _ray_side_l.is_colliding():
				target_lane_offset = RouteData.LANE_OUT_LEFT
				_overtake_cooldown = 4.5
	else:
		# Oncoming lanes: -6.2 (left), -2.95 (right)
		if absf(target_lane_offset - RouteData.LANE_IN_LEFT) < 1.2:
			if _ray_side_r != null and not _ray_side_r.is_colliding():
				target_lane_offset = RouteData.LANE_IN_RIGHT
				_overtake_cooldown = 4.5
		else:
			if _ray_side_l != null and not _ray_side_l.is_colliding():
				target_lane_offset = RouteData.LANE_IN_LEFT
				_overtake_cooldown = 4.5
