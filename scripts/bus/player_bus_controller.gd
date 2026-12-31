class_name PlayerBusController
extends VehicleBody3D

# Heavy 14,500 kg 6-Wheel Indian AC Sleeper Coach controller with progressive
# air-brake physics, weight transfer, animated door/steering/gauges, lights,
# turn indicators, horn reaction trigger, and bus stop detection.

const BUS_MASS: float = 14500.0
const MAX_ENGINE_FORCE: float = 34000.0
const MAX_REVERSE_FORCE: float = 14000.0
const MAX_BRAKE_FORCE: float = 1450.0
const MAX_STEER_ANGLE: float = 0.56
const MAX_SPEED_KMH: float = 96.0
const MAX_REVERSE_KMH: float = 24.0

var route: RouteData
var mats: PBRMaterialLibrary
var _refs: Dictionary = {}

var _steer_angle: float = 0.0
var _door_anim: float = 0.0
var _ind_timer: float = 0.0
var _ind_blink_on: bool = false
var _was_heavy_braking: bool = false
var _horn_emit_timer: float = 0.0
var _current_s: float = 36.0
var _rpm: float = 650.0
var _dust_emitters: Array[GPUParticles3D] = []
var _crash_cooldown: float = 0.0
var _prev_velocity: Vector3 = Vector3.ZERO


func setup(route_data: RouteData, material_lib: PBRMaterialLibrary) -> void:
	route = route_data
	mats = material_lib
	collision_layer = 2 # PlayerBus
	collision_mask = 1 | 4 | 8 # Environment | TrafficAI | TollBarrier

	mass = BUS_MASS
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.72, 0.15)
	linear_damp = 0.08
	angular_damp = 0.52

	# Realistic heavy coach bounce/friction material for wall, railing & cliff collisions
	var phys_mat: PhysicsMaterial = PhysicsMaterial.new()
	phys_mat.friction = 0.74
	phys_mat.bounce = 0.14
	physics_material_override = phys_mat

	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)

	_build_collision()
	_build_wheels()
	_refs = BusMeshBuilder.build_coach(self, mats)
	reset_to_start()


func _on_body_entered(body: Node) -> void:
	if _crash_cooldown > 0.0:
		return
	var impact_speed: float = _prev_velocity.length()
	if impact_speed < 2.2:
		return
	var is_road: bool = (body.name == "RoadBody")
	if is_road and absf(global_transform.basis.y.dot(Vector3.UP)) > 0.85:
		return
	var intensity: float = clampf(impact_speed / 22.0, 0.25, 1.0)
	_trigger_crash(intensity, body.name != "MountainTerrainBody")


func _trigger_crash(intensity: float, show_msg: bool = true) -> void:
	_crash_cooldown = 0.45
	AudioManager.play_crash_impact(intensity)
	GameState.crash_impact.emit(intensity)
	# Realistic speed bleed on solid impact
	linear_velocity *= lerpf(0.88, 0.55, intensity)
	if show_msg and intensity > 0.35:
		GameState.emit_status("Impact! Stay on the highway!", 1.4)


func _build_collision() -> void:
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.48, 2.58, 11.2)
	cs.shape = shape
	cs.position = Vector3(0.0, 2.02, 0.0)
	add_child(cs)


func _build_wheels() -> void:
	# 6-wheel heavy Indian sleeper coach: Front steer + Dual Rear Drive/Tag axles
	var wheel_specs: Array[Dictionary] = [
		{"name": "Wheel_FL", "pos": Vector3(1.16, 0.54, 3.55), "steer": true, "drive": false, "left": true},
		{"name": "Wheel_FR", "pos": Vector3(-1.16, 0.54, 3.55), "steer": true, "drive": false, "left": false},
		{"name": "Wheel_RL1", "pos": Vector3(1.14, 0.54, -2.25), "steer": false, "drive": true, "left": true},
		{"name": "Wheel_RR1", "pos": Vector3(-1.14, 0.54, -2.25), "steer": false, "drive": true, "left": false},
		{"name": "Wheel_RL2", "pos": Vector3(1.14, 0.54, -3.70), "steer": false, "drive": true, "left": true},
		{"name": "Wheel_RR2", "pos": Vector3(-1.14, 0.54, -3.70), "steer": false, "drive": true, "left": false},
	]
	for spec: Dictionary in wheel_specs:
		var w: VehicleWheel3D = VehicleWheel3D.new()
		w.name = str(spec["name"])
		w.position = spec["pos"] as Vector3
		w.use_as_steering = bool(spec["steer"])
		w.use_as_traction = bool(spec["drive"])
		w.wheel_radius = 0.52
		w.wheel_rest_length = 0.24
		w.wheel_friction_slip = 2.45
		w.wheel_roll_influence = 0.07
		w.suspension_travel = 0.26
		w.suspension_stiffness = 62.0
		w.suspension_max_force = 98000.0
		w.damping_compression = 4.2
		w.damping_relaxation = 5.4
		add_child(w)
		BusMeshBuilder.build_wheel_mesh(w, mats, bool(spec["left"]))

		# Attach sunlit tire dust / damp mist GPUParticles3D trail to every rear wheel
		if bool(spec["drive"]):
			var p: GPUParticles3D = _make_tire_dust_emitter()
			p.position = (spec["pos"] as Vector3) + Vector3(0.0, -0.34, -0.58)
			add_child(p)
			_dust_emitters.append(p)


func _make_tire_dust_emitter() -> GPUParticles3D:
	var gp: GPUParticles3D = GPUParticles3D.new()
	gp.amount = 18
	gp.lifetime = 0.85
	gp.preprocess = 0.0
	gp.speed_scale = 1.0
	gp.explosiveness = 0.0
	gp.randomness = 0.35
	gp.local_coords = false
	gp.emitting = false
	gp.visibility_aabb = AABB(Vector3(-4.0, -2.0, -10.0), Vector3(8.0, 5.0, 14.0))

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.35, -1.0)
	pm.spread = 24.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0.0, 0.45, 0.0)
	pm.damping_min = 0.6
	pm.damping_max = 1.4
	pm.scale_min = 0.55
	pm.scale_max = 1.65

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	grad.colors = PackedColorArray([
		Color(0.86, 0.72, 0.54, 0.0),
		Color(0.88, 0.74, 0.56, 0.36),
		Color(0.80, 0.68, 0.54, 0.0),
	])
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	gp.process_material = pm

	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.85, 0.85)
	qm.material = mats.dust_particle_mat
	gp.draw_pass_1 = qm
	return gp


func reset_to_start() -> void:
	if route == null:
		return
	_current_s = 36.0
	var start_xf: Transform3D = route.get_transform(_current_s, RouteData.LANE_OUT_LEFT, 0.45, false)
	global_transform = start_xf
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	_steer_angle = 0.0
	GameState.bus_gear = GameState.Gear.DRIVE
	GameState.reset_route_progress()
	_prev_velocity = Vector3.ZERO
	GameState.emit_status("Jaipur ISBT Terminal • Release brake & drive along NH-48!", 3.5)


func recover_to_road() -> void:
	if route == null:
		return
	var safe_s: float = clampf(_current_s, 18.0, RouteData.TOTAL_LENGTH - 24.0)
	global_transform = route.get_transform(safe_s, RouteData.LANE_OUT_LEFT, 0.55, false)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	_steer_angle = 0.0
	_prev_velocity = Vector3.ZERO
	GameState.touch_throttle = 0.0
	GameState.touch_brake = 0.0
	GameState.bus_gear = GameState.Gear.DRIVE
	GameState.emit_status("Bus recovered safely to highway!", 2.2)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("headlights"):
		cycle_headlights()
	elif event.is_action_pressed("indicator_left"):
		toggle_left_indicator()
	elif event.is_action_pressed("indicator_right"):
		toggle_right_indicator()
	elif event.is_action_pressed("toggle_door"):
		toggle_door()
	elif event.is_action_pressed("gear_toggle"):
		cycle_gear()


func cycle_headlights() -> void:
	GameState.headlight_level = (GameState.headlight_level + 1) % 3
	var names: Array[String] = ["Headlights OFF", "Low Beam ON", "High Beam ON"]
	GameState.emit_status(names[GameState.headlight_level], 1.6)


func toggle_left_indicator() -> void:
	GameState.left_indicator = not GameState.left_indicator
	if GameState.left_indicator:
		GameState.right_indicator = false


func toggle_right_indicator() -> void:
	GameState.right_indicator = not GameState.right_indicator
	if GameState.right_indicator:
		GameState.left_indicator = false


func toggle_door() -> void:
	if absf(GameState.bus_speed_kmh) > 6.0 and not GameState.door_open:
		GameState.emit_status("Stop bus safely to open door!", 1.8)
		return
	GameState.door_open = not GameState.door_open
	AudioManager.play_air_brake(0.35)
	if GameState.door_open and GameState.at_bus_stop:
		GameState.emit_status("Passengers boarding at " + GameState.current_stop_name, 2.5)


func cycle_gear() -> void:
	if absf(GameState.bus_speed_kmh) > 5.0:
		GameState.emit_status("Slow down before changing gear!", 1.6)
		return
	match GameState.bus_gear:
		GameState.Gear.DRIVE:
			GameState.bus_gear = GameState.Gear.REVERSE
		GameState.Gear.REVERSE:
			GameState.bus_gear = GameState.Gear.NEUTRAL
		GameState.Gear.NEUTRAL:
			GameState.bus_gear = GameState.Gear.DRIVE
	AudioManager.play_air_brake(0.28)


func _physics_process(delta: float) -> void:
	if route == null or GameState.paused:
		return

	if _crash_cooldown > 0.0:
		_crash_cooldown = maxf(0.0, _crash_cooldown - delta)

	# Detect sudden impulse velocity loss (wheel/chassis impacts against railings, poles, traffic)
	var dv: float = (_prev_velocity - linear_velocity).length()
	if _crash_cooldown <= 0.0 and dv > 5.8 and _prev_velocity.length() > 4.0:
		_trigger_crash(clampf(dv / 16.0, 0.30, 1.0), true)
	_prev_velocity = linear_velocity

	# Auto-recover safely if the bus drives off a cliff and falls deep into a gorge
	if global_position.y < route.get_road_y(_current_s) - 34.0:
		recover_to_road()
		GameState.emit_status("Fell into gorge — recovered back to highway!", 2.8)
		return

	# Read combined keyboard + mobile HUD touch inputs
	var kb_throttle: float = Input.get_action_strength("throttle")
	var kb_brake: float = Input.get_action_strength("brake")
	var kb_steer: float = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var kb_handbrake: bool = Input.is_action_pressed("handbrake")

	var throttle_in: float = clampf(maxf(kb_throttle, GameState.touch_throttle), 0.0, 1.0)
	var brake_in: float = clampf(maxf(kb_brake, GameState.touch_brake), 0.0, 1.0)
	var steer_in: float = clampf(kb_steer + GameState.touch_steer, -1.0, 1.0)
	var handbrake: bool = kb_handbrake or GameState.touch_handbrake

	# Forward signed speed along bus +Z
	var fwd: Vector3 = global_transform.basis.z.normalized()
	var fwd_speed_ms: float = linear_velocity.dot(fwd)
	var speed_kmh: float = fwd_speed_ms * 3.6
	var abs_speed: float = absf(speed_kmh)

	# Speed-sensitive steering (smoother & safer at highway speeds!)
	var speed_factor: float = clampf(1.0 - (abs_speed / 120.0) * 0.58, 0.36, 1.0)
	var target_steer: float = steer_in * MAX_STEER_ANGLE * speed_factor
	_steer_angle = lerpf(_steer_angle, target_steer, clampf(delta * 5.2, 0.0, 1.0))
	steering = _steer_angle

	# Heavy diesel torque & gear logic
	var desired_engine: float = 0.0
	var desired_brake: float = 0.0

	match GameState.bus_gear:
		GameState.Gear.DRIVE:
			if speed_kmh < MAX_SPEED_KMH:
				var curve_factor: float = clampf(1.0 - (speed_kmh / (MAX_SPEED_KMH + 18.0)) * 0.65, 0.25, 1.0)
				desired_engine = throttle_in * MAX_ENGINE_FORCE * curve_factor
			desired_brake = brake_in * MAX_BRAKE_FORCE
		GameState.Gear.REVERSE:
			if speed_kmh > -MAX_REVERSE_KMH:
				desired_engine = -throttle_in * MAX_REVERSE_FORCE
			desired_brake = brake_in * MAX_BRAKE_FORCE
		GameState.Gear.NEUTRAL:
			desired_engine = 0.0
			desired_brake = brake_in * MAX_BRAKE_FORCE

	if handbrake:
		desired_brake = MAX_BRAKE_FORCE * 1.45
		desired_engine = 0.0

	# Safety auto-brake gently if door left open above walking pace
	if GameState.door_open and abs_speed > 10.0:
		desired_brake = maxf(desired_brake, MAX_BRAKE_FORCE * 0.45)

	engine_force = desired_engine
	brake = desired_brake

	# Air-brake hiss on heavy braking release
	var heavy_braking: bool = (brake_in > 0.65 or handbrake) and abs_speed > 6.0
	if heavy_braking:
		GameState.air_pressure = maxf(0.45, GameState.air_pressure - delta * 0.14)
	else:
		if _was_heavy_braking:
			AudioManager.play_air_brake(0.75)
		GameState.air_pressure = minf(1.0, GameState.air_pressure + delta * 0.18)
	_was_heavy_braking = heavy_braking

	# Horn handling + notifying AI traffic to yield left
	var horn_pressed: bool = Input.is_action_pressed("horn") or GameState.horn_active
	AudioManager.set_horn_active(horn_pressed)
	if horn_pressed:
		_horn_emit_timer -= delta
		if _horn_emit_timer <= 0.0:
			GameState.notify_horn(global_position)
			_horn_emit_timer = 0.25

	# Smooth diesel RPM simulation across automatic 6-speed ratios
	var rpm_ratio: float = fmod(abs_speed, 22.0) / 22.0
	var target_rpm: float = 650.0 + clampf(throttle_in * 780.0 + rpm_ratio * 1180.0 + (abs_speed / MAX_SPEED_KMH) * 520.0, 0.0, 1850.0)
	_rpm = lerpf(_rpm, target_rpm, clampf(delta * 5.0, 0.0, 1.0))

	# Update global telemetry
	GameState.bus_position = global_position
	GameState.bus_forward = fwd
	GameState.bus_speed_kmh = speed_kmh
	GameState.bus_rpm = _rpm
	GameState.bus_throttle = throttle_in
	GameState.bus_brake = brake_in
	GameState.bus_steering = _steer_angle / MAX_STEER_ANGLE

	_update_visual_animations(delta, brake_in > 0.1 or handbrake)
	_update_route_progress()


func _update_visual_animations(delta: float, braking: bool) -> void:
	# Rotating steering wheel synced to steer angle
	var sw: Node3D = _refs["steering_wheel"] as Node3D
	if sw != null:
		sw.rotation.z = -_steer_angle * 6.8

	# Cockpit analog needles
	var spd_n: Node3D = _refs["speed_needle"] as Node3D
	if spd_n != null:
		spd_n.rotation.z = lerpf(1.9, -1.9, clampf(absf(GameState.bus_speed_kmh) / 110.0, 0.0, 1.0))
	var rpm_n: Node3D = _refs["rpm_needle"] as Node3D
	if rpm_n != null:
		rpm_n.rotation.z = lerpf(1.9, -1.9, clampf((_rpm - 500.0) / 2200.0, 0.0, 1.0))

	# Hydraulic double-leaf passenger door swing animation
	var target_door: float = 1.0 if GameState.door_open else 0.0
	_door_anim = lerpf(_door_anim, target_door, clampf(delta * 3.8, 0.0, 1.0))
	var df: Node3D = _refs["door_front"] as Node3D
	var dr: Node3D = _refs["door_rear"] as Node3D
	if df != null:
		df.rotation.y = _door_anim * 1.48
	if dr != null:
		dr.rotation.y = -_door_anim * 1.48

	# Headlight beams & emissive lens intensity
	var hl_lvl: int = GameState.headlight_level
	var hl_low_l: SpotLight3D = _refs["headlight_low_l"] as SpotLight3D
	var hl_low_r: SpotLight3D = _refs["headlight_low_r"] as SpotLight3D
	var hl_high_l: SpotLight3D = _refs["headlight_high_l"] as SpotLight3D
	var hl_high_r: SpotLight3D = _refs["headlight_high_r"] as SpotLight3D
	if hl_low_l != null:
		hl_low_l.visible = (hl_lvl >= 1)
		hl_low_r.visible = (hl_lvl >= 1)
		hl_high_l.visible = (hl_lvl == 2)
		hl_high_r.visible = (hl_lvl == 2)
	var beam_cones: Array = _refs["beam_cones"] as Array
	for c_var: Variant in beam_cones:
		var cone: MeshInstance3D = c_var as MeshInstance3D
		if cone != null:
			cone.visible = (hl_lvl >= 1)
			var sc_len: float = 1.0 if hl_lvl == 1 else 1.48
			cone.scale = Vector3(1.0, sc_len, 1.0)
	var hl_mats: Array = _refs["headlight_mats"] as Array
	for m_var: Variant in hl_mats:
		var m: StandardMaterial3D = m_var as StandardMaterial3D
		if m != null:
			m.emission_energy_multiplier = 0.0 if hl_lvl == 0 else (4.2 if hl_lvl == 1 else 6.8)

	# Speed-proportional rear tire dust / damp mist trails
	var spd_abs: float = absf(GameState.bus_speed_kmh)
	var dust_active: bool = (spd_abs > 10.0) and (GameState.graphics_quality != GameState.GraphicsQuality.LOW)
	var dust_ratio: float = clampf((spd_abs - 10.0) / 70.0, 0.12, 1.0)
	for gp: GPUParticles3D in _dust_emitters:
		if is_instance_valid(gp):
			gp.emitting = dust_active
			gp.amount_ratio = dust_ratio
			gp.speed_scale = 0.7 + dust_ratio * 0.9

	# Brake & Reverse emissive lights
	var bm: StandardMaterial3D = _refs["brake_mat"] as StandardMaterial3D
	if bm != null:
		bm.emission_energy_multiplier = 4.6 if braking else 0.8
	var rm: StandardMaterial3D = _refs["reverse_mat"] as StandardMaterial3D
	if rm != null:
		rm.emission_energy_multiplier = 3.2 if GameState.bus_gear == GameState.Gear.REVERSE else 0.0

	# Blinking left/right turn indicators with relay click
	var any_ind: bool = GameState.left_indicator or GameState.right_indicator
	if any_ind:
		_ind_timer -= delta
		if _ind_timer <= 0.0:
			_ind_blink_on = not _ind_blink_on
			_ind_timer = 0.42
			AudioManager.play_indicator_click(_ind_blink_on)
	else:
		_ind_blink_on = false
		_ind_timer = 0.0

	var il: StandardMaterial3D = _refs["ind_left_mat"] as StandardMaterial3D
	var ir: StandardMaterial3D = _refs["ind_right_mat"] as StandardMaterial3D
	if il != null:
		il.emission_energy_multiplier = 4.2 if (GameState.left_indicator and _ind_blink_on) else 0.0
	if ir != null:
		ir.emission_energy_multiplier = 4.2 if (GameState.right_indicator and _ind_blink_on) else 0.0


func _update_route_progress() -> void:
	_current_s = route.estimate_s_near(global_position, _current_s)
	GameState.route_distance = _current_s
	GameState.total_route_length = RouteData.TOTAL_LENGTH

	var next_idx: int = GameState.next_stop_index
	if next_idx < route.stops.size():
		var stop: Dictionary = route.stops[next_idx]
		var stop_s: float = float(stop["s"])
		var stop_name: String = str(stop["name"])
		var dist_to_stop: float = maxf(0.0, stop_s - _current_s)
		GameState.next_stop_name = stop_name
		GameState.next_stop_distance = dist_to_stop

		if absf(_current_s - stop_s) < 16.0:
			GameState.at_bus_stop = true
			GameState.current_stop_name = stop_name
			if absf(GameState.bus_speed_kmh) < 4.0 and GameState.door_open:
				GameState.stops_completed += 1
				GameState.bus_stop_reached.emit(next_idx, stop_name)
				GameState.emit_status("Stop Completed: " + stop_name + " (+100 pts)", 3.0)
				GameState.next_stop_index = next_idx + 1
				if GameState.next_stop_index >= route.stops.size():
					GameState.route_finished = true
					GameState.route_completed.emit()
		else:
			GameState.at_bus_stop = false
			GameState.current_stop_name = ""
