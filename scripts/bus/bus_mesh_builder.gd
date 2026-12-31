class_name BusMeshBuilder
extends RefCounted

# Builds a sleek, curved, beveled, multi-part Indian Volvo/BharatBenz-style
# AC Sleeper Mountain Coach (11.6m x 2.56m x 3.45m) facing +Z:
# - Clear-coat metallic-flake paint with bottom road-grime shader
# - Curved roof crown, rounded front/rear nose bevels, chrome bumper guards
# - Recessed tinted glass with visible interior seats
# - Roof AC pods + tubular chrome luggage carrier rack with travel bags
# - Detailed wheel rims with spokes, lug nuts & tire tread sidewalls
# - Volumetric headlight beam cones + real SpotLight3D beams + Contact AO quad
# Auto-loads res://assets/models/bus/player_bus.glb if present.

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
		"beam_cones": [] as Array[MeshInstance3D],
		"speed_needle": null,
		"rpm_needle": null,
		"mirror_left_quad": null,
		"mirror_right_quad": null,
	}

	# Grounded contact AO shadow right beneath the heavy coach (eliminates floating look on all GPUs)
	var ao_quad: MeshInstance3D = mats.make_contact_ao_quad(3.85, 13.4, 0.05)
	ao_quad.name = "BusContactAO"
	parent.add_child(ao_quad)

	var custom: Node3D = AssetLoader.load_model_instance("bus/player_bus.glb")
	if custom != null:
		parent.add_child(custom)
		return refs

	var body_root: Node3D = Node3D.new()
	body_root.name = "CoachVisuals"
	parent.add_child(body_root)

	# Clear-coat metallic-flake luxury livery with lower chassis grime
	var ivory_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.94, 0.92, 0.88), 0.16, 0.38)
	var crimson_mat: ShaderMaterial = mats.make_vehicle_grime_paint(Color(0.68, 0.10, 0.11), 0.62)
	var saffron_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.94, 0.44, 0.06), 0.16, 0.56)
	var green_trim_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.08, 0.48, 0.22), 0.20, 0.46)
	var dash_mat: StandardMaterial3D = StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.09, 0.10, 0.12)
	dash_mat.roughness = 0.62
	var seat_mat: StandardMaterial3D = StandardMaterial3D.new()
	seat_mat.albedo_color = Color(0.42, 0.15, 0.17)
	seat_mat.roughness = 0.78
	var tarp_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.14, 0.34, 0.56), 0.52, 0.10)

	# Emissive lighting materials
	var hl_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.95, 0.82), 4.2, Color(0.96, 0.96, 0.92))
	var brake_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.08, 0.05), 0.9, Color(0.58, 0.06, 0.05))
	var rev_mat: StandardMaterial3D = mats.make_emissive(Color(0.95, 0.98, 1.0), 0.0, Color(0.75, 0.78, 0.82))
	var ind_l_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.56, 0.02), 0.0, Color(0.65, 0.36, 0.04))
	var ind_r_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.56, 0.02), 0.0, Color(0.65, 0.36, 0.04))
	var led_amber_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.70, 0.10), 2.8)
	var drl_mat: StandardMaterial3D = mats.make_emissive(Color(0.92, 0.97, 1.0), 3.4)

	refs["headlight_mats"] = [hl_mat]
	refs["brake_mat"] = brake_mat
	refs["reverse_mat"] = rev_mat
	refs["ind_left_mat"] = ind_l_mat
	refs["ind_right_mat"] = ind_r_mat

	# Dark underbody frame rail
	_box(body_root, Vector3(2.46, 0.24, 11.15), Vector3(0.0, 0.78, 0.0), mats.dark_metal_mat)
	# Lower sculpted crimson skirt panels with clear-coat grime shader
	_box(body_root, Vector3(2.54, 1.06, 11.12), Vector3(0.0, 1.44, 0.0), crimson_mat)
	# Smoothly rounded side beltline bevels (eliminates sharp boxy corners!)
	for sx: float in [-1.26, 1.26]:
		_cyl(body_root, 0.13, 0.13, 11.08, Vector3(sx, 1.94, 0.0), saffron_mat, 12, Vector3(90.0, 0.0, 0.0))
		_cyl(body_root, 0.11, 0.11, 11.08, Vector3(sx, 0.92, 0.0), mats.dark_metal_mat, 10, Vector3(90.0, 0.0, 0.0))
	# Tricolor dynamic coach accent stripe
	_box(body_root, Vector3(2.59, 0.18, 11.00), Vector3(0.0, 1.88, 0.0), saffron_mat)
	_box(body_root, Vector3(2.60, 0.08, 10.96), Vector3(0.0, 1.72, 0.0), ivory_mat)
	_box(body_root, Vector3(2.60, 0.07, 10.92), Vector3(0.0, 1.63, 0.0), green_trim_mat)

	# Upper curved aerodynamic roof crown (smooth cylinder shoulders + flat central deck)
	_box(body_root, Vector3(2.14, 0.22, 11.00), Vector3(0.0, 3.28, 0.0), ivory_mat)
	for sx: float in [-1.07, 1.07]:
		_cyl(body_root, 0.19, 0.19, 11.04, Vector3(sx, 3.20, 0.0), ivory_mat, 14, Vector3(90.0, 0.0, 0.0))
	# Smooth rounded front & rear nose caps (aerodynamic coach brow!)
	_cyl(body_root, 0.26, 0.26, 2.22, Vector3(0.0, 3.16, 5.46), crimson_mat, 14, Vector3(0.0, 0.0, 90.0))
	_cyl(body_root, 0.26, 0.26, 2.22, Vector3(0.0, 3.16, -5.46), crimson_mat, 14, Vector3(0.0, 0.0, 90.0))
	_cyl(body_root, 0.24, 0.24, 2.26, Vector3(0.0, 1.12, 5.56), crimson_mat, 14, Vector3(0.0, 0.0, 90.0))
	_cyl(body_root, 0.22, 0.22, 2.26, Vector3(0.0, 1.12, -5.56), crimson_mat, 14, Vector3(0.0, 0.0, 90.0))

	# Front & Rear rounded corner vertical A/D pillars
	for sx: float in [-1.18, 1.18]:
		_cyl(body_root, 0.14, 0.14, 2.18, Vector3(sx, 2.12, 5.48), crimson_mat, 12, Vector3(-4.0, 0.0, 0.0))
		_cyl(body_root, 0.14, 0.14, 2.18, Vector3(sx, 2.12, -5.48), crimson_mat, 12)

	# Rear solid sculpted bulkhead
	_box(body_root, Vector3(2.42, 1.54, 0.24), Vector3(0.0, 2.52, -5.58), crimson_mat)

	# Front & Rear chrome tubular bumper guards (authentic Indian highway coach!)
	_box(body_root, Vector3(2.58, 0.44, 0.34), Vector3(0.0, 0.86, 5.66), mats.dark_metal_mat)
	for by: float in [0.78, 1.04]:
		_cyl(body_root, 0.035, 0.035, 2.18, Vector3(0.0, by, 5.88), mats.chrome_mat, 10, Vector3(0.0, 0.0, 90.0))
	for gx: float in [-0.62, 0.62]:
		_cyl(body_root, 0.035, 0.035, 0.56, Vector3(gx, 0.96, 5.88), mats.chrome_mat, 10)
	_box(body_root, Vector3(2.58, 0.40, 0.28), Vector3(0.0, 0.84, -5.68), mats.dark_metal_mat)
	_cyl(body_root, 0.032, 0.032, 2.24, Vector3(0.0, 0.82, -5.85), mats.chrome_mat, 10, Vector3(0.0, 0.0, 90.0))

	# Front recessed radiator grille with chrome louvers
	_box(body_root, Vector3(1.18, 0.40, 0.08), Vector3(0.0, 1.18, 5.74), mats.dark_metal_mat)
	for g: int in range(4):
		_box(body_root, Vector3(1.12, 0.035, 0.10), Vector3(0.0, 1.03 + float(g) * 0.095, 5.78), mats.chrome_mat)

	# Recessed window pillars & panoramic tinted glass
	var pillar_zs: Array[float] = [-5.35, -3.55, -1.65, 0.28, 2.22, 4.12, 5.42]
	for i: int in range(pillar_zs.size()):
		var pz: float = pillar_zs[i]
		for sx: float in [-1.22, 1.22]:
			var w_z: float = 0.18 if (i > 0 and i < pillar_zs.size() - 1) else 0.24
			_box(body_root, Vector3(0.14, 1.20, w_z), Vector3(sx, 2.52, pz), mats.dark_metal_mat)

	for i: int in range(pillar_zs.size() - 1):
		var z_mid: float = (pillar_zs[i] + pillar_zs[i + 1]) * 0.5
		var seg_len: float = (pillar_zs[i + 1] - pillar_zs[i]) - 0.16
		# Slightly recessed glass panes (-0.04 inward) for real window depth!
		_box(body_root, Vector3(0.04, 1.12, seg_len), Vector3(-1.21, 2.52, z_mid), mats.glass_dark_mat)
		if i != 5:
			_box(body_root, Vector3(0.04, 1.12, seg_len), Vector3(1.21, 2.52, z_mid), mats.glass_dark_mat)

	# Panoramic raked front windshield + dual wiper blades
	_box(body_root, Vector3(2.30, 1.24, 0.04), Vector3(0.0, 2.54, 5.62), mats.glass_windshield_mat, Vector3(-5.5, 0.0, 0.0))
	for wx: float in [-0.52, 0.42]:
		_box(body_root, Vector3(0.03, 0.68, 0.03), Vector3(wx, 2.18, 5.69), mats.dark_metal_mat, Vector3(0.0, 0.0, 22.0))

	# Destination LED matrix board
	_box(body_root, Vector3(1.62, 0.24, 0.08), Vector3(0.0, 3.22, 5.71), mats.dark_metal_mat)
	var dest_lbl: Label3D = Label3D.new()
	dest_lbl.text = "SHIMLA ⇄ JAIPUR  VOLVO AC"
	dest_lbl.position = Vector3(0.0, 3.22, 5.77)
	dest_lbl.pixel_size = 0.0044
	dest_lbl.font_size = 24
	dest_lbl.modulate = Color(1.0, 0.78, 0.16)
	dest_lbl.shaded = false
	dest_lbl.outline_size = 2
	body_root.add_child(dest_lbl)
	_box(body_root, Vector3(1.42, 0.16, 0.06), Vector3(0.0, 3.12, -5.73), led_amber_mat)

	# Dual aerodynamic Roof AC Pods (rounded flanks)
	for az: float in [-2.6, 2.2]:
		_box(body_root, Vector3(1.62, 0.30, 2.25), Vector3(0.0, 3.48, az), ivory_mat)
		for sx: float in [-0.81, 0.81]:
			_cyl(body_root, 0.15, 0.15, 2.25, Vector3(sx, 3.48, az), ivory_mat, 10, Vector3(90.0, 0.0, 0.0))
		_box(body_root, Vector3(1.38, 0.07, 1.80), Vector3(0.0, 3.65, az), mats.dark_metal_mat)

	# Authentic Chrome Roof Luggage Carrier Rack + strapped travel tarps between AC pods
	for rx: float in [-0.95, 0.95]:
		_cyl(body_root, 0.025, 0.025, 2.55, Vector3(rx, 3.56, -0.20), mats.chrome_mat, 8, Vector3(90.0, 0.0, 0.0))
	for rz: float in [-1.35, -0.60, 0.15, 0.90]:
		_cyl(body_root, 0.022, 0.022, 1.92, Vector3(0.0, 3.43, rz), mats.chrome_mat, 8, Vector3(0.0, 0.0, 90.0))
		for rx: float in [-0.95, 0.95]:
			_cyl(body_root, 0.022, 0.022, 0.22, Vector3(rx, 3.46, rz), mats.dark_metal_mat, 6)
	_box(body_root, Vector3(1.48, 0.34, 1.35), Vector3(-0.08, 3.60, -0.24), tarp_mat)
	_box(body_root, Vector3(1.52, 0.05, 0.08), Vector3(-0.08, 3.78, -0.52), mats.curb_yellow_mat)
	_box(body_root, Vector3(1.52, 0.05, 0.08), Vector3(-0.08, 3.78, 0.05), mats.curb_yellow_mat)

	# Luggage bay panel seams & chrome latches along flanks
	for hz: float in [-0.8, 0.9, 2.5]:
		for sx: float in [-1.28, 1.28]:
			_box(body_root, Vector3(0.03, 0.72, 1.48), Vector3(sx, 1.24, hz), crimson_mat)
			_box(body_root, Vector3(0.04, 0.04, 0.24), Vector3(sx, 1.04, hz), mats.chrome_mat)

	# Sculpted rounded wheel arch flares
	for wz: float in [3.55, -2.25, -3.70]:
		for sx: float in [-1.27, 1.27]:
			_box(body_root, Vector3(0.11, 0.14, 1.26), Vector3(sx, 1.12, wz), mats.dark_metal_mat)

	# Twin LED Projector Headlights, glowing DRL strips, fog lamps & Volumetric Beam Cones!
	var beam_cones: Array[MeshInstance3D] = []
	for sx: float in [-0.94, 0.94]:
		_box(body_root, Vector3(0.46, 0.22, 0.10), Vector3(sx, 1.18, 5.72), hl_mat)
		_box(body_root, Vector3(0.48, 0.045, 0.11), Vector3(sx, 1.32, 5.73), drl_mat)
		_box(body_root, Vector3(0.24, 0.14, 0.10), Vector3(sx, 0.84, 5.75), hl_mat)
		var ind_m: StandardMaterial3D = ind_l_mat if sx > 0.0 else ind_r_mat
		_box(body_root, Vector3(0.18, 0.18, 0.12), Vector3(sx * 1.20, 1.18, 5.68), ind_m)

		var cone: MeshInstance3D = mats.make_headlight_beam_cone(18.0, 2.75, false)
		cone.position = Vector3(sx, 1.14, 14.8)
		cone.rotation_degrees = Vector3(-94.0, 0.0, 0.0)
		body_root.add_child(cone)
		beam_cones.append(cone)
	refs["beam_cones"] = beam_cones

	# Real SpotLight3D beams (Low & High)
	var low_l: SpotLight3D = _make_headlight(body_root, Vector3(0.92, 1.18, 5.88), Vector3(-11.0, 180.0, 0.0), 38.0, 36.0, 4.4, Color(1.0, 0.92, 0.76))
	var low_r: SpotLight3D = _make_headlight(body_root, Vector3(-0.92, 1.18, 5.88), Vector3(-11.0, 180.0, 0.0), 38.0, 36.0, 4.4, Color(1.0, 0.92, 0.76))
	var high_l: SpotLight3D = _make_headlight(body_root, Vector3(0.84, 1.22, 5.88), Vector3(-3.0, 180.0, 0.0), 82.0, 28.0, 6.0, Color(1.0, 0.96, 0.88))
	var high_r: SpotLight3D = _make_headlight(body_root, Vector3(-0.84, 1.22, 5.88), Vector3(-3.0, 180.0, 0.0), 82.0, 28.0, 6.0, Color(1.0, 0.96, 0.88))
	high_l.visible = false
	high_r.visible = false
	refs["headlight_low_l"] = low_l
	refs["headlight_low_r"] = low_r
	refs["headlight_high_l"] = high_l
	refs["headlight_high_r"] = high_r

	# Rear LED Taillight / Brake / Reverse / Indicator clusters
	for sx: float in [-0.96, 0.96]:
		_box(body_root, Vector3(0.44, 0.24, 0.08), Vector3(sx, 1.38, -5.72), brake_mat)
		_box(body_root, Vector3(0.24, 0.14, 0.08), Vector3(sx, 1.10, -5.72), rev_mat)
		var r_ind_m: StandardMaterial3D = ind_l_mat if sx > 0.0 else ind_r_mat
		_box(body_root, Vector3(0.18, 0.24, 0.09), Vector3(sx * 1.20, 1.38, -5.71), r_ind_m)
	_box(body_root, Vector3(1.22, 0.08, 0.06), Vector3(0.0, 3.24, -5.73), brake_mat)
	for mx: float in [-1.02, -0.45, 0.45, 1.02]:
		_box(body_root, Vector3(0.12, 0.06, 0.06), Vector3(mx, 3.38, 5.70), led_amber_mat)

	# === ANIMATED HYDRAULIC PASSENGER DOOR (Left flank +X) ===
	var door_f_pivot: Node3D = Node3D.new()
	door_f_pivot.name = "DoorFrontPivot"
	door_f_pivot.position = Vector3(1.24, 2.02, 5.34)
	body_root.add_child(door_f_pivot)
	_box(door_f_pivot, Vector3(0.08, 2.18, 0.60), Vector3(0.0, -0.02, -0.31), ivory_mat)
	_box(door_f_pivot, Vector3(0.10, 1.10, 0.44), Vector3(0.0, 0.34, -0.31), mats.glass_dark_mat)

	var door_r_pivot: Node3D = Node3D.new()
	door_r_pivot.name = "DoorRearPivot"
	door_r_pivot.position = Vector3(1.24, 2.02, 4.18)
	body_root.add_child(door_r_pivot)
	_box(door_r_pivot, Vector3(0.08, 2.18, 0.58), Vector3(0.0, -0.02, 0.29), ivory_mat)
	_box(door_r_pivot, Vector3(0.10, 1.10, 0.42), Vector3(0.0, 0.34, 0.29), mats.glass_dark_mat)
	refs["door_front"] = door_f_pivot
	refs["door_rear"] = door_r_pivot

	# === INTERIOR RHD COCKPIT ===
	_box(body_root, Vector3(2.36, 0.66, 0.72), Vector3(0.0, 1.56, 5.18), dash_mat)
	_box(body_root, Vector3(0.76, 0.24, 0.36), Vector3(-0.74, 1.94, 5.04), dash_mat, Vector3(18.0, 0.0, 0.0))
	var gauge_bg: StandardMaterial3D = StandardMaterial3D.new()
	gauge_bg.albedo_color = Color(0.05, 0.08, 0.11)
	gauge_bg.emission_enabled = true
	gauge_bg.emission = Color(0.10, 0.38, 0.48)
	gauge_bg.emission_energy_multiplier = 1.4
	_cyl(body_root, 0.095, 0.095, 0.02, Vector3(-0.62, 1.96, 4.87), gauge_bg, 16, Vector3(72.0, 0.0, 0.0))
	_cyl(body_root, 0.095, 0.095, 0.02, Vector3(-0.86, 1.96, 4.87), gauge_bg, 16, Vector3(72.0, 0.0, 0.0))
	var needle_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.28, 0.12), 2.8)
	var spd_n: Node3D = Node3D.new()
	spd_n.position = Vector3(-0.62, 1.96, 4.855)
	spd_n.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	body_root.add_child(spd_n)
	_box(spd_n, Vector3(0.012, 0.075, 0.012), Vector3(0.0, 0.035, 0.0), needle_mat)
	var rpm_n: Node3D = Node3D.new()
	rpm_n.position = Vector3(-0.86, 1.96, 4.855)
	rpm_n.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	body_root.add_child(rpm_n)
	_box(rpm_n, Vector3(0.012, 0.075, 0.012), Vector3(0.0, 0.035, 0.0), needle_mat)
	refs["speed_needle"] = spd_n
	refs["rpm_needle"] = rpm_n

	_cyl(body_root, 0.04, 0.048, 0.55, Vector3(-0.74, 1.76, 4.76), mats.dark_metal_mat, 10, Vector3(62.0, 0.0, 0.0))
	var sw_pivot: Node3D = Node3D.new()
	sw_pivot.name = "SteeringWheelPivot"
	sw_pivot.position = Vector3(-0.74, 1.88, 4.52)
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
	_box(sw_pivot, Vector3(0.40, 0.038, 0.025), Vector3.ZERO, mats.dark_metal_mat)
	_box(sw_pivot, Vector3(0.045, 0.20, 0.025), Vector3(0.0, -0.10, 0.0), mats.dark_metal_mat)
	_cyl(sw_pivot, 0.065, 0.065, 0.04, Vector3.ZERO, mats.chrome_mat, 12, Vector3(90.0, 0.0, 0.0))
	refs["steering_wheel"] = sw_pivot

	_box(body_root, Vector3(0.56, 0.16, 0.54), Vector3(-0.74, 1.46, 4.16), seat_mat)
	_box(body_root, Vector3(0.54, 0.78, 0.14), Vector3(-0.74, 1.88, 3.92), seat_mat)
	for rz: int in range(6):
		var sz: float = 2.6 - float(rz) * 1.28
		for sx: float in [-0.72, 0.72]:
			_box(body_root, Vector3(0.86, 0.16, 0.52), Vector3(sx, 1.42, sz), seat_mat)
			_box(body_root, Vector3(0.84, 0.76, 0.14), Vector3(sx, 1.84, sz - 0.24), seat_mat)

	# Dual aerodynamic wing mirrors
	for is_left: bool in [true, false]:
		var sx: float = 1.0 if is_left else -1.0
		_cyl(body_root, 0.028, 0.028, 0.48, Vector3(sx * 1.42, 2.74, 5.38), mats.dark_metal_mat, 8, Vector3(0.0, 0.0, 90.0))
		_box(body_root, Vector3(0.16, 0.50, 0.11), Vector3(sx * 1.62, 2.52, 5.44), mats.dark_metal_mat)
		var q: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(0.24, 0.44)
		q.mesh = qm
		q.material_override = mats.mirror_mat_left if is_left else mats.mirror_mat_right
		q.position = Vector3(sx * 1.54, 2.52, 5.38)
		q.rotation_degrees = Vector3(0.0, 180.0 - sx * 12.0, 0.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body_root.add_child(q)
		if is_left:
			refs["mirror_left_quad"] = q
		else:
			refs["mirror_right_quad"] = q

	return refs


static func build_wheel_mesh(parent: Node3D, mats: PBRMaterialLibrary, is_left_side: bool) -> void:
	# Detailed rubber tire with torus sidewall curvature, deep-dish alloy rim, spokes & lug nuts
	var tire_core: CylinderMesh = CylinderMesh.new()
	tire_core.top_radius = 0.515
	tire_core.bottom_radius = 0.515
	tire_core.height = 0.28
	tire_core.radial_segments = 24
	var tc_mi: MeshInstance3D = MeshInstance3D.new()
	tc_mi.mesh = tire_core
	tc_mi.material_override = mats.rubber_mat
	tc_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(tc_mi)

	var sidewall: TorusMesh = TorusMesh.new()
	sidewall.inner_radius = 0.30
	sidewall.outer_radius = 0.525
	sidewall.rings = 24
	sidewall.ring_segments = 12
	var sw_mi: MeshInstance3D = MeshInstance3D.new()
	sw_mi.mesh = sidewall
	sw_mi.material_override = mats.rubber_mat
	sw_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(sw_mi)

	var rim: CylinderMesh = CylinderMesh.new()
	rim.top_radius = 0.295
	rim.bottom_radius = 0.295
	rim.height = 0.31
	rim.radial_segments = 18
	var rim_mi: MeshInstance3D = MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.material_override = mats.chrome_mat
	rim_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(rim_mi)

	var side_x: float = 0.16 if is_left_side else -0.16
	# Radial chrome spokes + center hub cap
	var hub: CylinderMesh = CylinderMesh.new()
	hub.top_radius = 0.105
	hub.bottom_radius = 0.115
	hub.height = 0.07
	hub.radial_segments = 12
	var hub_mi: MeshInstance3D = MeshInstance3D.new()
	hub_mi.mesh = hub
	hub_mi.material_override = mats.dark_metal_mat
	hub_mi.position = Vector3(side_x, 0.0, 0.0)
	hub_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	parent.add_child(hub_mi)

	var nut_m: CylinderMesh = CylinderMesh.new()
	nut_m.top_radius = 0.022
	nut_m.bottom_radius = 0.022
	nut_m.height = 0.04
	nut_m.radial_segments = 6
	for n: int in range(6):
		var ang: float = float(n) * (TAU / 6.0)
		var nut: MeshInstance3D = MeshInstance3D.new()
		nut.mesh = nut_m
		nut.material_override = mats.chrome_mat
		nut.position = Vector3(side_x + (0.015 if is_left_side else -0.015), cos(ang) * 0.18, sin(ang) * 0.18)
		nut.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		parent.add_child(nut)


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
