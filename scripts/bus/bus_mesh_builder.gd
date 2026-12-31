class_name BusMeshBuilder
extends RefCounted

# Builds a detailed photorealistic Indian AC Sleeper Coach (11.6m x 2.56m x 3.45m)
# oriented facing +Z (+X = left/passenger door, -X = right/driver RHD cockpit).
# Automatically loads res://assets/models/bus/player_bus.glb if provided.

static func build_coach(parent: Node3D, mats: PBRMaterialLibrary) -> Dictionary:
	var refs: Dictionary = {
		"steering_wheel": null,
		"door_front": null,
		"door_rear": null,
		"headlight_mats": [] as Array[StandardMaterial3D],
		"brake_mat": null,
		"reverse_mat": null,
		"ind_left_mat": null,
		"ind_right_mat": null,
		"headlight_low_l": null,
		"headlight_low_r": null,
		"headlight_high_l": null,
		"headlight_high_r": null,
		"speed_needle": null,
		"rpm_needle": null,
		"mirror_left_quad": null,
		"mirror_right_quad": null,
	}

	var custom: Node3D = AssetLoader.load_model_instance("bus/player_bus.glb")
	if custom != null:
		parent.add_child(custom)
		return refs

	var body_root: Node3D = Node3D.new()
	body_root.name = "CoachVisuals"
	parent.add_child(body_root)

	# Premium Indian luxury coach livery: pearl ivory upper, royal saffron/crimson lower
	var ivory_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.93, 0.91, 0.87), 0.22, 0.35)
	var crimson_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.68, 0.11, 0.11), 0.20, 0.56)
	var saffron_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.92, 0.44, 0.06), 0.22, 0.48)
	var green_trim_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.08, 0.48, 0.22), 0.24, 0.42)
	var interior_mat: StandardMaterial3D = StandardMaterial3D.new()
	interior_mat.albedo_color = Color(0.14, 0.14, 0.16)
	interior_mat.roughness = 0.85
	var dash_mat: StandardMaterial3D = StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.10, 0.11, 0.13)
	dash_mat.roughness = 0.65
	var seat_mat: StandardMaterial3D = StandardMaterial3D.new()
	seat_mat.albedo_color = Color(0.42, 0.16, 0.18)
	seat_mat.roughness = 0.78

	# Emissive lighting materials
	var hl_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.96, 0.86), 3.6, Color(0.96, 0.96, 0.92))
	var brake_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.08, 0.05), 0.8, Color(0.58, 0.06, 0.05))
	var rev_mat: StandardMaterial3D = mats.make_emissive(Color(0.95, 0.98, 1.0), 0.0, Color(0.75, 0.78, 0.82))
	var ind_l_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.56, 0.02), 0.0, Color(0.65, 0.36, 0.04))
	var ind_r_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.56, 0.02), 0.0, Color(0.65, 0.36, 0.04))
	var led_amber_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.70, 0.10), 2.4)

	refs["headlight_mats"] = [hl_mat]
	refs["brake_mat"] = brake_mat
	refs["reverse_mat"] = rev_mat
	refs["ind_left_mat"] = ind_l_mat
	refs["ind_right_mat"] = ind_r_mat

	# Lower chassis floor & luggage skirt body
	_box(body_root, Vector3(2.54, 0.24, 11.4), Vector3(0.0, 0.82, 0.0), mats.dark_metal_mat)
	# Lower crimson skirt panels (with wheel-well visual break via side trim)
	_box(body_root, Vector3(2.56, 1.08, 11.45), Vector3(0.0, 1.46, 0.0), crimson_mat)
	# Tricolor & saffron speed livery beltline
	_box(body_root, Vector3(2.58, 0.26, 11.48), Vector3(0.0, 1.88, 0.0), saffron_mat)
	_box(body_root, Vector3(2.59, 0.09, 11.50), Vector3(0.0, 1.72, 0.0), ivory_mat)
	_box(body_root, Vector3(2.59, 0.08, 11.50), Vector3(0.0, 1.63, 0.0), green_trim_mat)
	# Upper pearl-ivory coach shell
	_box(body_root, Vector3(2.54, 0.32, 11.40), Vector3(0.0, 3.22, 0.0), ivory_mat)
	# Rear solid bulkhead
	_box(body_root, Vector3(2.54, 1.56, 0.22), Vector3(0.0, 2.52, -5.62), crimson_mat)
	# Lower front bumper & chrome bullbar accent
	_box(body_root, Vector3(2.58, 0.56, 0.36), Vector3(0.0, 0.92, 5.66), mats.dark_metal_mat)
	_box(body_root, Vector3(2.60, 0.14, 0.40), Vector3(0.0, 0.84, 5.70), mats.chrome_mat)
	# Front radiator grille slats
	_box(body_root, Vector3(1.18, 0.42, 0.08), Vector3(0.0, 1.18, 5.76), mats.dark_metal_mat)
	for g: int in range(3):
		_box(body_root, Vector3(1.12, 0.04, 0.10), Vector3(0.0, 1.06 + float(g) * 0.12, 5.78), mats.chrome_mat)
	# Rear bumper
	_box(body_root, Vector3(2.58, 0.46, 0.28), Vector3(0.0, 0.86, -5.68), mats.dark_metal_mat)

	# Structural window pillars along left & right sides (keeps interior hollow for cockpit cam!)
	var pillar_zs: Array[float] = [-5.52, -3.55, -1.60, 0.35, 2.30, 4.18, 5.56]
	for i: int in range(pillar_zs.size()):
		var pz: float = pillar_zs[i]
		for sx: float in [-1.22, 1.22]:
			# Skip front pillar on passenger door side right at door opening
			var h: float = 1.22
			var w_z: float = 0.20 if (i > 0 and i < pillar_zs.size() - 1) else 0.26
			_box(body_root, Vector3(0.11, h, w_z), Vector3(sx, 2.52, pz), crimson_mat if i == 0 else mats.dark_metal_mat)

	# Tinted panoramic side windows (dark reflective Fresnel glass)
	for i: int in range(pillar_zs.size() - 1):
		var z_mid: float = (pillar_zs[i] + pillar_zs[i + 1]) * 0.5
		var seg_len: float = (pillar_zs[i + 1] - pillar_zs[i]) - 0.18
		# Right flank windows (all closed)
		_box(body_root, Vector3(0.04, 1.14, seg_len), Vector3(-1.24, 2.52, z_mid), mats.glass_dark_mat)
		# Left flank windows (leave front segment i==4 as hydraulic passenger door!)
		if i != 5:
			_box(body_root, Vector3(0.04, 1.14, seg_len), Vector3(1.24, 2.52, z_mid), mats.glass_dark_mat)

	# Panoramic curved front windshield (semi-transparent so cockpit view is crystal clear!)
	_box(body_root, Vector3(2.38, 1.26, 0.04), Vector3(0.0, 2.54, 5.66), mats.glass_windshield_mat, Vector3(-5.0, 0.0, 0.0))
	# Curved roof brow & LED destination board
	_box(body_root, Vector3(2.50, 0.36, 0.38), Vector3(0.0, 3.24, 5.56), crimson_mat)
	_box(body_root, Vector3(1.56, 0.24, 0.08), Vector3(0.0, 3.24, 5.74), mats.dark_metal_mat)
	var dest_lbl: Label3D = Label3D.new()
	dest_lbl.text = "JAIPUR ⇄ AJMER  AC SLEEPER"
	dest_lbl.position = Vector3(0.0, 3.24, 5.80)
	dest_lbl.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	dest_lbl.pixel_size = 0.0046
	dest_lbl.font_size = 24
	dest_lbl.modulate = Color(1.0, 0.78, 0.16)
	dest_lbl.shaded = false
	dest_lbl.outline_size = 2
	body_root.add_child(dest_lbl)
	# Rear subtle destination strip
	_box(body_root, Vector3(1.42, 0.18, 0.06), Vector3(0.0, 3.12, -5.73), led_amber_mat)

	# Dual sleek Roof AC Condenser Pods
	for az: float in [-2.2, 2.0]:
		_box(body_root, Vector3(1.78, 0.34, 2.65), Vector3(0.0, 3.52, az), ivory_mat)
		_box(body_root, Vector3(1.50, 0.08, 2.15), Vector3(0.0, 3.70, az), mats.dark_metal_mat)

	# Luggage bay seams along flanks
	for hz: float in [-0.8, 0.9, 2.5]:
		for sx: float in [-1.29, 1.29]:
			_box(body_root, Vector3(0.02, 0.72, 1.50), Vector3(sx, 1.22, hz), crimson_mat)
			_box(body_root, Vector3(0.04, 0.04, 0.24), Vector3(sx, 1.05, hz), mats.chrome_mat)

	# Front Wheel Arches
	for wz: float in [3.55, -2.25, -3.70]:
		for sx: float in [-1.26, 1.26]:
			_box(body_root, Vector3(0.10, 0.14, 1.28), Vector3(sx, 1.12, wz), mats.dark_metal_mat)

	# Twin LED Projector Headlights, fog lamps, front turn signals
	for sx: float in [-0.94, 0.94]:
		_box(body_root, Vector3(0.46, 0.22, 0.10), Vector3(sx, 1.16, 5.75), hl_mat)
		_box(body_root, Vector3(0.24, 0.14, 0.10), Vector3(sx, 0.84, 5.77), hl_mat)
		var ind_m: StandardMaterial3D = ind_l_mat if sx > 0.0 else ind_r_mat
		_box(body_root, Vector3(0.18, 0.18, 0.12), Vector3(sx * 1.22, 1.16, 5.72), ind_m)

	# Real SpotLight3D beams for Low and High Beam
	var low_l: SpotLight3D = _make_headlight(body_root, Vector3(0.92, 1.18, 5.88), Vector3(-11.0, 180.0, 0.0), 34.0, 34.0, 3.8, Color(1.0, 0.94, 0.80))
	var low_r: SpotLight3D = _make_headlight(body_root, Vector3(-0.92, 1.18, 5.88), Vector3(-11.0, 180.0, 0.0), 34.0, 34.0, 3.8, Color(1.0, 0.94, 0.80))
	var high_l: SpotLight3D = _make_headlight(body_root, Vector3(0.84, 1.22, 5.88), Vector3(-3.0, 180.0, 0.0), 75.0, 26.0, 5.2, Color(1.0, 0.98, 0.92))
	var high_r: SpotLight3D = _make_headlight(body_root, Vector3(-0.84, 1.22, 5.88), Vector3(-3.0, 180.0, 0.0), 75.0, 26.0, 5.2, Color(1.0, 0.98, 0.92))
	high_l.visible = false
	high_r.visible = false
	refs["headlight_low_l"] = low_l
	refs["headlight_low_r"] = low_r
	refs["headlight_high_l"] = high_l
	refs["headlight_high_r"] = high_r

	# Rear LED Taillight / Brake / Reverse / Indicator clusters
	for sx: float in [-0.98, 0.98]:
		_box(body_root, Vector3(0.42, 0.24, 0.08), Vector3(sx, 1.38, -5.74), brake_mat)
		_box(body_root, Vector3(0.24, 0.14, 0.08), Vector3(sx, 1.10, -5.74), rev_mat)
		var r_ind_m: StandardMaterial3D = ind_l_mat if sx > 0.0 else ind_r_mat
		_box(body_root, Vector3(0.18, 0.24, 0.09), Vector3(sx * 1.20, 1.38, -5.73), r_ind_m)
	# Upper rear brake light strip
	_box(body_root, Vector3(1.10, 0.08, 0.06), Vector3(0.0, 3.26, -5.73), brake_mat)

	# Roof marker clearance LEDs
	for mx: float in [-1.05, -0.45, 0.45, 1.05]:
		_box(body_root, Vector3(0.12, 0.06, 0.06), Vector3(mx, 3.40, 5.72), led_amber_mat)

	# === ANIMATED HYDRAULIC PASSENGER DOOR (Left flank +X, front bay) ===
	var door_f_pivot: Node3D = Node3D.new()
	door_f_pivot.name = "DoorFrontPivot"
	door_f_pivot.position = Vector3(1.26, 2.02, 5.44)
	body_root.add_child(door_f_pivot)
	_box(door_f_pivot, Vector3(0.08, 2.18, 0.62), Vector3(0.0, -0.02, -0.32), ivory_mat)
	_box(door_f_pivot, Vector3(0.10, 1.12, 0.46), Vector3(0.0, 0.34, -0.32), mats.glass_dark_mat)

	var door_r_pivot: Node3D = Node3D.new()
	door_r_pivot.name = "DoorRearPivot"
	door_r_pivot.position = Vector3(1.26, 2.02, 4.24)
	body_root.add_child(door_r_pivot)
	_box(door_r_pivot, Vector3(0.08, 2.18, 0.60), Vector3(0.0, -0.02, 0.30), ivory_mat)
	_box(door_r_pivot, Vector3(0.10, 1.12, 0.44), Vector3(0.0, 0.34, 0.30), mats.glass_dark_mat)
	refs["door_front"] = door_f_pivot
	refs["door_rear"] = door_r_pivot

	# === INTERIOR RHD COCKPIT (Driver on RIGHT = -X, facing +Z) ===
	_box(body_root, Vector3(2.38, 0.68, 0.72), Vector3(0.0, 1.56, 5.20), dash_mat)
	# Curved instrument binnacle right in front of driver
	_box(body_root, Vector3(0.76, 0.24, 0.36), Vector3(-0.74, 1.94, 5.06), dash_mat, Vector3(18.0, 0.0, 0.0))
	# Gauge backings
	var gauge_bg: StandardMaterial3D = StandardMaterial3D.new()
	gauge_bg.albedo_color = Color(0.05, 0.08, 0.11)
	gauge_bg.emission_enabled = true
	gauge_bg.emission = Color(0.08, 0.32, 0.42)
	gauge_bg.emission_energy_multiplier = 1.2
	_cyl(body_root, 0.095, 0.095, 0.02, Vector3(-0.62, 1.96, 4.89), gauge_bg, 16, Vector3(72.0, 0.0, 0.0))
	_cyl(body_root, 0.095, 0.095, 0.02, Vector3(-0.86, 1.96, 4.89), gauge_bg, 16, Vector3(72.0, 0.0, 0.0))
	var needle_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.25, 0.10), 2.5)
	var spd_n: Node3D = Node3D.new()
	spd_n.position = Vector3(-0.62, 1.96, 4.875)
	spd_n.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	body_root.add_child(spd_n)
	_box(spd_n, Vector3(0.012, 0.075, 0.012), Vector3(0.0, 0.035, 0.0), needle_mat)
	var rpm_n: Node3D = Node3D.new()
	rpm_n.position = Vector3(-0.86, 1.96, 4.875)
	rpm_n.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	body_root.add_child(rpm_n)
	_box(rpm_n, Vector3(0.012, 0.075, 0.012), Vector3(0.0, 0.035, 0.0), needle_mat)
	refs["speed_needle"] = spd_n
	refs["rpm_needle"] = rpm_n

	# Steering column & animated 3-spoke coach steering wheel
	_cyl(body_root, 0.04, 0.048, 0.55, Vector3(-0.74, 1.76, 4.78), mats.dark_metal_mat, 10, Vector3(62.0, 0.0, 0.0))
	var sw_pivot: Node3D = Node3D.new()
	sw_pivot.name = "SteeringWheelPivot"
	sw_pivot.position = Vector3(-0.74, 1.88, 4.54)
	sw_pivot.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	body_root.add_child(sw_pivot)
	var sw_torus: TorusMesh = TorusMesh.new()
	sw_torus.inner_radius = 0.19
	sw_torus.outer_radius = 0.225
	sw_torus.rings = 24
	sw_torus.ring_segments = 10
	var sw_mi: MeshInstance3D = MeshInstance3D.new()
	sw_mi.mesh = sw_torus
	sw_mi.material_override = mats.rubber_mat
	sw_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sw_pivot.add_child(sw_mi)
	_box(sw_pivot, Vector3(0.40, 0.038, 0.025), Vector3(0.0, 0.0, 0.0), mats.dark_metal_mat)
	_box(sw_pivot, Vector3(0.045, 0.20, 0.025), Vector3(0.0, -0.10, 0.0), mats.dark_metal_mat)
	_cyl(sw_pivot, 0.065, 0.065, 0.04, Vector3.ZERO, mats.chrome_mat, 12, Vector3(90.0, 0.0, 0.0))
	refs["steering_wheel"] = sw_pivot

	# Driver seat (RHD) + passenger seat rows silhouette
	_box(body_root, Vector3(0.56, 0.16, 0.54), Vector3(-0.74, 1.46, 4.18), seat_mat)
	_box(body_root, Vector3(0.54, 0.78, 0.14), Vector3(-0.74, 1.88, 3.94), seat_mat)
	for rz: int in range(6):
		var sz: float = 2.6 - float(rz) * 1.28
		for sx: float in [-0.72, 0.72]:
			_box(body_root, Vector3(0.86, 0.16, 0.52), Vector3(sx, 1.42, sz), seat_mat)
			_box(body_root, Vector3(0.84, 0.76, 0.14), Vector3(sx, 1.84, sz - 0.24), seat_mat)

	# === DUAL EXTERIOR WING MIRRORS (linked to SubViewport textures in Cockpit Cam!) ===
	for is_left: bool in [true, false]:
		var sx: float = 1.0 if is_left else -1.0
		_box(body_root, Vector3(0.46, 0.05, 0.05), Vector3(sx * 1.42, 2.74, 5.42), mats.dark_metal_mat)
		_box(body_root, Vector3(0.16, 0.48, 0.10), Vector3(sx * 1.62, 2.52, 5.48), mats.dark_metal_mat)
		var q: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(0.24, 0.44)
		q.mesh = qm
		q.material_override = mats.mirror_mat_left if is_left else mats.mirror_mat_right
		# Mirror glass faces backward (-Z) toward driver cockpit
		q.position = Vector3(sx * 1.54, 2.52, 5.42)
		q.rotation_degrees = Vector3(0.0, 180.0 - sx * 12.0, 0.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body_root.add_child(q)
		if is_left:
			refs["mirror_left_quad"] = q
		else:
			refs["mirror_right_quad"] = q

	return refs


static func build_wheel_mesh(parent: Node3D, mats: PBRMaterialLibrary, is_left_side: bool) -> void:
	var tire: CylinderMesh = CylinderMesh.new()
	tire.top_radius = 0.52
	tire.bottom_radius = 0.52
	tire.height = 0.30
	tire.radial_segments = 20
	var tire_mi: MeshInstance3D = MeshInstance3D.new()
	tire_mi.mesh = tire
	tire_mi.material_override = mats.rubber_mat
	tire_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(tire_mi)

	var rim: CylinderMesh = CylinderMesh.new()
	rim.top_radius = 0.29
	rim.bottom_radius = 0.29
	rim.height = 0.32
	rim.radial_segments = 16
	var rim_mi: MeshInstance3D = MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.material_override = mats.chrome_mat
	rim_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(rim_mi)

	var hub_x: float = 0.165 if is_left_side else -0.165
	var hub: CylinderMesh = CylinderMesh.new()
	hub.top_radius = 0.11
	hub.bottom_radius = 0.11
	hub.height = 0.06
	hub.radial_segments = 10
	var hub_mi: MeshInstance3D = MeshInstance3D.new()
	hub_mi.mesh = hub
	hub_mi.material_override = mats.dark_metal_mat
	hub_mi.position = Vector3(hub_x, 0.0, 0.0)
	hub_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(hub_mi)


static func _make_headlight(
	parent: Node3D,
	pos: Vector3,
	rot_deg: Vector3,
	rng: float,
	angle: float,
	energy: float,
	color: Color
) -> SpotLight3D:
	var sl: SpotLight3D = SpotLight3D.new()
	sl.position = pos
	sl.rotation_degrees = rot_deg
	sl.spot_range = rng
	sl.spot_angle = angle
	sl.light_energy = energy
	sl.light_color = color
	sl.shadow_enabled = false
	parent.add_child(sl)
	return sl


static func _box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _cyl(
	parent: Node3D,
	top_r: float,
	bot_r: float,
	height: float,
	pos: Vector3,
	mat: Material,
	segs: int = 12,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi
