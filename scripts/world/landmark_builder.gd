class_name LandmarkBuilder
extends RefCounted

# Builds dense, authentic procedural Indian roadside landmarks with clean
# plug-and-play .glb overrides via AssetLoader:
# - City Bus Terminal (steel truss shelter, pillars, benches, departure signage)
# - FASTag Toll Plaza (flared apron, booths, overhead signage, animated boom barriers)
# - Sharma Ji Roadside Dhaba (canopy, charpais, warm string bulbs, parked trucks, water tank)
# - Village/Town Market Shopfronts (stucco buildings, awnings, signage, streetlights)
# - Bus Stop Shelters, Highway Overhead Green Gantries, NH-48 KM Milestones, Speed Breakers

var mats: PBRMaterialLibrary
var route: RouteData


func _init(material_lib: PBRMaterialLibrary, route_data: RouteData) -> void:
	mats = material_lib
	route = route_data


func _try_override(model_rel_path: String, parent: Node3D, xform: Transform3D) -> bool:
	var custom: Node3D = AssetLoader.load_model_instance("environment/" + model_rel_path)
	if custom != null:
		custom.transform = xform
		parent.add_child(custom)
		return true
	return false


func _add_box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	collidable: bool = false,
	vis_range: float = 280.0,
	cast_shadow: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_shadow
	mi.visibility_range_end = vis_range
	mi.visibility_range_end_margin = 25.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)

	if collidable:
		var body: StaticBody3D = StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		body.rotation_degrees = rot_deg
		var col: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
	return mi


func _add_cyl(
	parent: Node3D,
	top_r: float,
	bot_r: float,
	height: float,
	pos: Vector3,
	mat: Material,
	segs: int = 10,
	rot_deg: Vector3 = Vector3.ZERO,
	vis_range: float = 220.0
) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = segs
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.visibility_range_end = vis_range
	mi.visibility_range_end_margin = 20.0
	parent.add_child(mi)
	return mi


func _add_sign_label(
	parent: Node3D,
	text: String,
	pos: Vector3,
	rot_deg: Vector3,
	pixel_size: float = 0.014,
	color: Color = Color(0.98, 0.98, 0.95),
	font_size: int = 38,
	outline_size: int = 6
) -> Label3D:
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = rot_deg
	lbl.pixel_size = pixel_size
	lbl.font_size = font_size
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.85)
	lbl.outline_size = outline_size
	lbl.double_sided = true
	lbl.shaded = false
	lbl.visibility_range_end = 260.0
	parent.add_child(lbl)
	return lbl


func build_bus_terminal(parent: Node3D, s_center: float, title: String, side_sign: float = 1.0) -> void:
	var root: Node3D = Node3D.new()
	root.name = "BusTerminal"
	root.transform = route.get_transform(s_center, 0.0, 0.0, false)
	parent.add_child(root)

	if _try_override("terminal.glb", root, Transform3D.IDENTITY):
		return

	var base_x: float = 16.6 * side_sign
	# Raised concrete platform
	_add_box(root, Vector3(9.5, 0.42, 46.0), Vector3(base_x, 0.21, 0.0), mats.concrete_mat, Vector3.ZERO, true, 360.0)
	# Yellow-black platform edge kerb
	for i: int in range(23):
		var z: float = -22.0 + float(i) * 2.0
		var cm: Material = mats.curb_yellow_mat if (i % 2 == 0) else mats.curb_black_mat
		_add_box(root, Vector3(0.45, 0.44, 1.98), Vector3(base_x - 4.7 * side_sign, 0.22, z), cm, Vector3.ZERO, false, 200.0)

	# Rear terminal building wall & offices
	_add_box(root, Vector3(3.6, 5.2, 40.0), Vector3(base_x + 3.2 * side_sign, 2.8, 0.0), mats.shop_wall_mats[0], Vector3.ZERO, true, 380.0)
	_add_box(root, Vector3(3.9, 0.7, 40.6), Vector3(base_x + 3.2 * side_sign, 5.65, 0.0), mats.shop_wall_mats[2], Vector3.ZERO, false, 380.0)
	# Glazed waiting hall windows
	for w: int in range(5):
		var wz: float = -14.0 + float(w) * 7.0
		_add_box(root, Vector3(0.12, 2.2, 4.2), Vector3(base_x + 1.38 * side_sign, 2.1, wz), mats.glass_dark_mat, Vector3.ZERO, false, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Structural steel pillars & cantilevered shelter canopy overhanging bay
	for p: int in range(6):
		var pz: float = -19.0 + float(p) * 7.6
		_add_cyl(root, 0.24, 0.28, 5.8, Vector3(base_x - 2.6 * side_sign, 3.1, pz), mats.dark_metal_mat, 10, Vector3.ZERO, 300.0)
		_add_cyl(root, 0.34, 0.38, 0.65, Vector3(base_x - 2.6 * side_sign, 0.65, pz), mats.curb_yellow_mat, 10, Vector3.ZERO, 220.0)
		# Roof cross beam
		_add_box(root, Vector3(11.6, 0.32, 0.36), Vector3(base_x - 1.2 * side_sign, 5.85, pz), mats.dark_metal_mat, Vector3.ZERO, false, 320.0)

	# Cantilever canopy roof slab
	_add_box(root, Vector3(12.6, 0.34, 46.5), Vector3(base_x - 1.1 * side_sign, 6.18, 0.0), mats.toll_blue_mat, Vector3.ZERO, false, 400.0)
	# Saffron fascia strip
	_add_box(root, Vector3(0.22, 1.15, 46.6), Vector3(base_x - 7.35 * side_sign, 6.15, 0.0), mats.awning_mats[3], Vector3.ZERO, false, 380.0)

	# Terminal signage facing both oncoming & departure directions
	_add_sign_label(
		root, title,
		Vector3(base_x - 7.52 * side_sign, 6.18, 0.0),
		Vector3(0.0, -90.0 * side_sign, 0.0),
		0.022, Color(1.0, 0.96, 0.85), 42, 8
	)
	_add_sign_label(
		root, "BAY 1  •  NH-48 EXPRESS  •  DEPARTURE",
		Vector3(base_x - 7.52 * side_sign, 5.50, 0.0),
		Vector3(0.0, -90.0 * side_sign, 0.0),
		0.011, Color(0.95, 0.86, 0.45), 28, 4
	)

	# Warm overhead tube lights under canopy
	for l: int in range(5):
		var lz: float = -16.0 + float(l) * 8.0
		_add_box(root, Vector3(0.25, 0.10, 2.6), Vector3(base_x - 2.6 * side_sign, 5.75, lz), mats.street_lamp_mat, Vector3.ZERO, false, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Waiting benches & passengers
	for b: int in range(4):
		var bz: float = -13.5 + float(b) * 9.0
		_add_box(root, Vector3(0.65, 0.46, 2.8), Vector3(base_x - 0.8 * side_sign, 0.65, bz), mats.guardrail_steel_mat, Vector3.ZERO, false, 160.0)
		_add_box(root, Vector3(0.12, 0.48, 2.8), Vector3(base_x - 0.48 * side_sign, 1.05, bz), mats.dark_metal_mat, Vector3.ZERO, false, 160.0)
		_add_passenger_figure(root, Vector3(base_x - 1.9 * side_sign, 0.42, bz + 1.2), b)

	# Subtle ground departure bay painted box
	_add_box(root, Vector3(3.4, 0.03, 14.0), Vector3(6.6 * side_sign, 0.025, 0.0), mats.curb_yellow_mat, Vector3.ZERO, false, 180.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(root, Vector3(2.9, 0.032, 13.4), Vector3(6.6 * side_sign, 0.026, 0.0), mats.concrete_dark_mat, Vector3.ZERO, false, 180.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func build_toll_plaza(parent: Node3D, s_center: float) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "TollPlaza"
	root.transform = route.get_transform(s_center, 0.0, 0.0, false)
	parent.add_child(root)

	if _try_override("toll_plaza.glb", root, Transform3D.IDENTITY):
		return root

	# Flared concrete plaza apron
	_add_box(root, Vector3(28.0, 0.08, 42.0), Vector3(0.0, -0.02, 0.0), mats.concrete_dark_mat, Vector3.ZERO, false, 420.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Overhead wide canopy roof
	_add_box(root, Vector3(29.0, 0.85, 13.5), Vector3(0.0, 6.9, 0.0), mats.toll_blue_mat, Vector3.ZERO, false, 460.0)
	_add_box(root, Vector3(29.4, 1.35, 0.35), Vector3(0.0, 6.95, -6.85), mats.toll_blue_mat, Vector3.ZERO, false, 460.0)
	_add_box(root, Vector3(29.4, 1.35, 0.35), Vector3(0.0, 6.95, 6.85), mats.toll_blue_mat, Vector3.ZERO, false, 460.0)
	# Yellow FASTag accent stripe
	_add_box(root, Vector3(29.5, 0.28, 0.38), Vector3(0.0, 6.32, -6.88), mats.curb_yellow_mat, Vector3.ZERO, false, 420.0)
	_add_box(root, Vector3(29.5, 0.28, 0.38), Vector3(0.0, 6.32, 6.88), mats.curb_yellow_mat, Vector3.ZERO, false, 420.0)

	# Overhead signage (visible facing approaching player from -Z!)
	_add_sign_label(
		root, "NH-48 TOLL PLAZA  •  FASTag ONLY",
		Vector3(0.0, 7.05, -7.12), Vector3(0.0, 180.0, 0.0),
		0.026, Color(1.0, 0.98, 0.90), 42, 8
	)
	_add_sign_label(
		root, "SLOW DOWN • 20 KM/H",
		Vector3(0.0, 6.45, -7.12), Vector3(0.0, 180.0, 0.0),
		0.013, Color(1.0, 0.85, 0.20), 28, 4
	)

	# Lane booths & concrete islands across 4 lanes (-9, -4.5, 0, +4.5, +9, +12.5)
	var island_xs: Array[float] = [-11.0, -4.6, 0.0, 4.6, 11.0]
	var boom_pivots: Array[Node3D] = []
	for i: int in range(island_xs.size()):
		var ix: float = island_xs[i]
		# Raised safety island
		_add_box(root, Vector3(1.4, 0.36, 14.5), Vector3(ix, 0.18, 0.0), mats.concrete_mat, Vector3.ZERO, true, 320.0)
		# Bullnose warning bollard at approach (-Z)
		_add_cyl(root, 0.28, 0.32, 1.15, Vector3(ix, 0.72, -6.9), mats.curb_yellow_mat, 10, Vector3.ZERO, 260.0)
		_add_cyl(root, 0.30, 0.30, 0.22, Vector3(ix, 0.95, -6.9), mats.barrier_red_mat, 10, Vector3.ZERO, 260.0)
		# Booth cabin
		_add_box(root, Vector3(1.3, 2.7, 3.6), Vector3(ix, 1.65, 0.0), mats.barrier_white_mat, Vector3.ZERO, true, 320.0)
		_add_box(root, Vector3(1.35, 1.0, 2.4), Vector3(ix, 2.05, 0.0), mats.glass_dark_mat, Vector3.ZERO, false, 260.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(root, Vector3(1.5, 0.32, 4.0), Vector3(ix, 3.12, 0.0), mats.toll_blue_mat, Vector3.ZERO, false, 320.0)
		# Canopy support column
		_add_cyl(root, 0.28, 0.32, 6.7, Vector3(ix, 3.35, -3.2), mats.concrete_mat, 10, Vector3.ZERO, 380.0)
		_add_cyl(root, 0.28, 0.32, 6.7, Vector3(ix, 3.35, 3.2), mats.concrete_mat, 10, Vector3.ZERO, 380.0)

		# Lane green/amber indicator lights overhead
		var lane_light_mat: Material = mats.make_emissive(Color(0.22, 1.0, 0.42), 2.8)
		if i == 0 or i == 1:
			lane_light_mat = mats.make_emissive(Color(1.0, 0.25, 0.18), 2.2)
		_add_box(root, Vector3(0.45, 0.45, 0.2), Vector3(ix + 2.2 if i < 4 else ix - 2.2, 6.1, -6.95), lane_light_mat, Vector3.ZERO, false, 280.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Animated striped boom barriers over outbound lanes (+2.95 and +6.2)
	for lane_idx: int in range(2):
		var anchor_x: float = 0.72 if lane_idx == 0 else 5.25
		var arm_len: float = 3.55 if lane_idx == 0 else 4.9
		var pivot: Node3D = Node3D.new()
		pivot.name = "BoomBarrier_%d" % lane_idx
		pivot.position = Vector3(anchor_x, 1.08, 3.8)
		root.add_child(pivot)

		# Motor box on island
		_add_box(root, Vector3(0.35, 1.08, 0.35), Vector3(anchor_x, 0.54, 3.8), mats.curb_yellow_mat, Vector3.ZERO, false, 220.0)

		# Striped barrier arm extending across lane (+X direction from anchor)
		var segs: int = 6
		var seg_len: float = arm_len / float(segs)
		for k: int in range(segs):
			var sm: Material = mats.barrier_red_mat if (k % 2 == 0) else mats.barrier_white_mat
			var smi: MeshInstance3D = MeshInstance3D.new()
			var bm: BoxMesh = BoxMesh.new()
			bm.size = Vector3(seg_len, 0.12, 0.08)
			smi.mesh = bm
			smi.material_override = sm
			smi.position = Vector3((float(k) + 0.5) * seg_len, 0.0, 0.0)
			pivot.add_child(smi)

		# Non-blocking trigger-friendly static collider on layer 4 (TollBarrier) for AI sensors
		var b_body: StaticBody3D = StaticBody3D.new()
		b_body.collision_layer = 8 # TollBarrier
		b_body.collision_mask = 0
		var b_col: CollisionShape3D = CollisionShape3D.new()
		var b_shape: BoxShape3D = BoxShape3D.new()
		b_shape.size = Vector3(arm_len, 0.25, 0.25)
		b_col.shape = b_shape
		b_col.position = Vector3(arm_len * 0.5, 0.0, 0.0)
		b_body.add_child(b_col)
		pivot.add_child(b_body)

		boom_pivots.append(pivot)

	# Attach lightweight animation driver script inline using a helper node
	var driver: Node = TollGateDriver.new()
	driver.name = "TollGateDriver"
	driver.set("plaza_s", s_center)
	driver.set("pivots", boom_pivots)
	root.add_child(driver)
	return root


class TollGateDriver extends Node:
	var plaza_s: float = 1400.0
	var pivots: Array[Node3D] = []
	var _angle: float = 0.0

	func _process(delta: float) -> void:
		var dist: float = absf(GameState.route_distance - plaza_s)
		var should_open: bool = (dist < 42.0) or (GameState.route_distance > plaza_s and dist < 60.0)
		var target_angle: float = 1.38 if should_open else 0.0
		_angle = lerpf(_angle, target_angle, clampf(delta * 2.8, 0.0, 1.0))
		for p: Node3D in pivots:
			if is_instance_valid(p):
				p.rotation.z = _angle


func build_dhaba(parent: Node3D, s_center: float) -> void:
	var root: Node3D = Node3D.new()
	root.name = "SharmaJiDhaba"
	root.transform = route.get_transform(s_center, 0.0, 0.0, false)
	parent.add_child(root)

	if _try_override("dhaba.glb", root, Transform3D.IDENTITY):
		return

	# Wide dusty gravel pull-in apron on left side (+X)
	_add_box(root, Vector3(24.0, 0.08, 62.0), Vector3(20.5, -0.02, 0.0), mats.gravel_apron_mat, Vector3.ZERO, false, 360.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Main Dhaba stucco building
	_add_box(root, Vector3(9.0, 4.1, 20.0), Vector3(26.5, 2.05, 0.0), mats.shop_wall_mats[1], Vector3.ZERO, true, 360.0)
	_add_box(root, Vector3(9.4, 0.55, 20.4), Vector3(26.5, 4.25, 0.0), mats.shop_wall_mats[0], Vector3.ZERO, false, 360.0)
	# Overhead colorful front shed/canopy
	_add_box(root, Vector3(7.6, 0.16, 22.0), Vector3(19.2, 3.35, 0.0), mats.awning_mats[3], Vector3(0.0, 0.0, 9.0), false, 340.0)
	for p: int in range(5):
		var pz: float = -9.5 + float(p) * 4.75
		_add_cyl(root, 0.09, 0.11, 3.1, Vector3(16.0, 1.55, pz), mats.wood_mat, 8, Vector3.ZERO, 220.0)

	# Signboard facing highway & approaching traffic
	_add_box(root, Vector3(0.24, 1.75, 11.5), Vector3(15.7, 4.45, 0.0), mats.barrier_red_mat, Vector3.ZERO, false, 360.0)
	_add_sign_label(
		root, "SHARMA JI DHABA\n24×7 CHAI • PARATHA • PARKING",
		Vector3(15.52, 4.48, 0.0), Vector3(0.0, -90.0, 0.0),
		0.017, Color(1.0, 0.92, 0.42), 36, 6
	)

	# Warm glowing Edison string bulbs under canopy
	for b: int in range(8):
		var bz: float = -9.2 + float(b) * 2.6
		var bulb: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		sm.radial_segments = 6
		sm.rings = 4
		bulb.mesh = sm
		bulb.material_override = mats.warm_bulb_mat
		bulb.position = Vector3(16.2, 2.82, bz)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulb.visibility_range_end = 200.0
		root.add_child(bulb)

	# Authentic warm OmniLight3D illuminating Dhaba front apron
	var warm_light: OmniLight3D = OmniLight3D.new()
	warm_light.light_color = Color(1.0, 0.72, 0.36)
	warm_light.light_energy = 2.6
	warm_light.omni_range = 20.0
	warm_light.shadow_enabled = false
	warm_light.position = Vector3(18.0, 3.0, 0.0)
	root.add_child(warm_light)

	# Traditional woven charpais (cots) outside
	for c: int in range(5):
		var cz: float = -7.5 + float(c) * 3.8
		var cx: float = 18.8 + float(c % 2) * 2.2
		_add_box(root, Vector3(1.15, 0.09, 2.0), Vector3(cx, 0.52, cz), mats.charpai_mat, Vector3.ZERO, false, 160.0)
		_add_box(root, Vector3(1.22, 0.11, 0.12), Vector3(cx, 0.52, cz - 1.0), mats.wood_mat, Vector3.ZERO, false, 140.0)
		_add_box(root, Vector3(1.22, 0.11, 0.12), Vector3(cx, 0.52, cz + 1.0), mats.wood_mat, Vector3.ZERO, false, 140.0)
		for lx: float in [-0.52, 0.52]:
			for lz: float in [-0.92, 0.92]:
				_add_cyl(root, 0.045, 0.04, 0.52, Vector3(cx + lx, 0.26, cz + lz), mats.wood_mat, 6, Vector3.ZERO, 120.0)

	# Overhead brick water tank tower beside Dhaba
	for lx: float in [-1.1, 1.1]:
		for lz: float in [-1.1, 1.1]:
			_add_box(root, Vector3(0.32, 6.2, 0.32), Vector3(26.5 + lx, 3.1, 15.0 + lz), mats.concrete_mat, Vector3.ZERO, false, 300.0)
	_add_cyl(root, 1.75, 1.75, 2.4, Vector3(26.5, 7.2, 15.0), mats.concrete_mat, 12, Vector3.ZERO, 340.0)

	# Parked colorful Indian truck silhouette at Dhaba yard
	var parked_truck: Node3D = TrafficMeshBuilder.build_vehicle_mesh(TrafficMeshBuilder.VehicleType.TRUCK, mats, 3)
	parked_truck.position = Vector3(18.0, 0.0, -21.0)
	parked_truck.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	root.add_child(parked_truck)

	var parked_auto: Node3D = TrafficMeshBuilder.build_vehicle_mesh(TrafficMeshBuilder.VehicleType.AUTO_RICKSHAW, mats, 1)
	parked_auto.position = Vector3(16.2, 0.0, 19.5)
	parked_auto.rotation_degrees = Vector3(0.0, -22.0, 0.0)
	root.add_child(parked_auto)


func build_bus_stop(parent: Node3D, s_center: float, stop_name: String) -> void:
	var root: Node3D = Node3D.new()
	root.name = "BusStop_%d" % int(s_center)
	root.transform = route.get_transform(s_center, 0.0, 0.0, false)
	parent.add_child(root)

	if _try_override("bus_stop.glb", root, Transform3D.IDENTITY):
		return

	var bx: float = 11.4
	# Concrete bay pad
	_add_box(root, Vector3(3.6, 0.22, 11.0), Vector3(bx, 0.11, 0.0), mats.concrete_mat, Vector3.ZERO, true, 240.0)
	# Back glass/metal panel + sloped roof
	_add_box(root, Vector3(0.18, 2.6, 7.8), Vector3(bx + 1.15, 1.5, 0.0), mats.concrete_dark_mat, Vector3.ZERO, false, 220.0)
	_add_box(root, Vector3(2.8, 0.18, 8.6), Vector3(bx + 0.1, 2.95, 0.0), mats.toll_blue_mat, Vector3(0.0, 0.0, -6.0), false, 250.0)
	for sz: float in [-3.6, 0.0, 3.6]:
		_add_cyl(root, 0.08, 0.09, 2.8, Vector3(bx + 1.0, 1.5, sz), mats.dark_metal_mat, 8, Vector3.ZERO, 220.0)
	# Bench
	_add_box(root, Vector3(0.55, 0.44, 4.6), Vector3(bx + 0.55, 0.44, 0.0), mats.guardrail_steel_mat, Vector3.ZERO, false, 160.0)
	# Stop sign board
	_add_box(root, Vector3(0.18, 0.65, 6.2), Vector3(bx - 1.2, 3.15, 0.0), mats.curb_yellow_mat, Vector3.ZERO, false, 260.0)
	_add_sign_label(root, stop_name.to_upper(), Vector3(bx - 1.32, 3.15, 0.0), Vector3(0.0, -90.0, 0.0), 0.011, Color(0.08, 0.09, 0.10), 26, 2)
	# Waiting commuters
	_add_passenger_figure(root, Vector3(bx - 0.3, 0.22, -1.6), 0)
	_add_passenger_figure(root, Vector3(bx - 0.2, 0.22, 1.8), 2)


func build_highway_gantry(parent: Node3D, s_pos: float, text_line: String) -> void:
	var root: Node3D = Node3D.new()
	root.name = "HighwayGantry_%d" % int(s_pos)
	root.transform = route.get_transform(s_pos, 0.0, 0.0, false)
	parent.add_child(root)

	# Steel truss columns on outer verges (+-10.2m)
	for sx: float in [-10.2, 10.2]:
		_add_cyl(root, 0.24, 0.28, 7.6, Vector3(sx, 3.8, 0.0), mats.guardrail_steel_mat, 10, Vector3.ZERO, 360.0)
	# Overhead horizontal truss bars
	_add_box(root, Vector3(21.4, 0.32, 0.32), Vector3(0.0, 7.2, 0.0), mats.guardrail_steel_mat, Vector3.ZERO, false, 400.0)
	_add_box(root, Vector3(21.4, 0.32, 0.32), Vector3(0.0, 6.2, 0.0), mats.guardrail_steel_mat, Vector3.ZERO, false, 400.0)
	# Large authentic green highway directional board over outbound lanes
	_add_box(root, Vector3(9.8, 2.2, 0.18), Vector3(4.5, 6.85, -0.25), mats.highway_green_sign_mat, Vector3.ZERO, false, 420.0)
	# Crisp white border frame
	_add_box(root, Vector3(10.0, 2.38, 0.12), Vector3(4.5, 6.85, -0.21), mats.barrier_white_mat, Vector3.ZERO, false, 400.0)
	_add_sign_label(
		root, text_line,
		Vector3(4.5, 6.85, -0.38), Vector3(0.0, 180.0, 0.0),
		0.018, Color(0.98, 0.99, 0.98), 34, 4
	)


func build_km_milestone(parent: Node3D, s_pos: float, km_label: String) -> void:
	var root: Node3D = Node3D.new()
	root.transform = route.get_transform(s_pos, 10.6, 0.0, false)
	parent.add_child(root)

	# Authentic Indian NH-48 yellow-topped white milestone
	_add_box(root, Vector3(0.28, 0.62, 0.56), Vector3(0.0, 0.31, 0.0), mats.barrier_white_mat, Vector3.ZERO, false, 180.0)
	_add_box(root, Vector3(0.30, 0.34, 0.58), Vector3(0.0, 0.78, 0.0), mats.milestone_yellow_mat, Vector3.ZERO, false, 180.0)
	_add_sign_label(root, km_label, Vector3(0.0, 0.55, -0.30), Vector3(0.0, 180.0, 0.0), 0.0085, Color(0.06, 0.06, 0.06), 28, 2)


func build_shopfront_row(parent: Node3D, s_start: float, s_end: float, side_sign: float, seed_offset: int) -> void:
	var shop_names: Array[String] = [
		"GUPTA KIRANA STORE",
		"SHREE BALAJI MEDICAL",
		"CHAI & SAMOSA POINT",
		"SHARMA AUTO WORKS",
		"RAJASTHAN SWEETS",
		"KISAN HARDWARE",
		"BHARAT MOBILE CARE",
		"ROYAL BARBER SHOP",
	]
	var cur_s: float = s_start
	var idx: int = seed_offset
	while cur_s < s_end - 8.0:
		var width_z: float = 9.0 + float((idx * 3) % 5) * 1.4
		var height_y: float = 4.2 + float((idx * 7) % 3) * 2.8 # 1 or 2 storey buildings
		var depth_x: float = 7.5 + float((idx * 5) % 3) * 1.1
		var mid_s: float = cur_s + width_z * 0.5
		var bx: float = (15.6 + depth_x * 0.5) * side_sign

		var node: Node3D = Node3D.new()
		node.transform = route.get_transform(mid_s, 0.0, 0.0, false)
		parent.add_child(node)

		if not _try_override("shop.glb", node, Transform3D(Basis.IDENTITY, Vector3(bx, 0.0, 0.0))):
			var wall_mat: Material = mats.shop_wall_mats[idx % mats.shop_wall_mats.size()]
			var awn_mat: Material = mats.awning_mats[idx % mats.awning_mats.size()]
			# Main building volume
			_add_box(node, Vector3(depth_x, height_y, width_z - 0.35), Vector3(bx, height_y * 0.5, 0.0), wall_mat, Vector3.ZERO, true, 320.0)
			# Roof parapet lip
			_add_box(node, Vector3(depth_x + 0.3, 0.45, width_z - 0.2), Vector3(bx, height_y + 0.22, 0.0), mats.concrete_mat, Vector3.ZERO, false, 300.0)
			# Corrugated awning extending toward footpath
			_add_box(node, Vector3(2.4, 0.12, width_z - 0.5), Vector3(bx - (depth_x * 0.5 + 1.0) * side_sign, 2.75, 0.0), awn_mat, Vector3(0.0, 0.0, 12.0 * side_sign), false, 260.0)
			# Dark rolling shutter doorway
			_add_box(node, Vector3(0.18, 2.35, width_z * 0.52), Vector3(bx - (depth_x * 0.5 + 0.02) * side_sign, 1.2, 0.0), mats.dark_metal_mat, Vector3.ZERO, false, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			# Upper floor window if 2-storey
			if height_y > 5.5:
				_add_box(node, Vector3(0.14, 1.2, 1.8), Vector3(bx - (depth_x * 0.5 + 0.02) * side_sign, 5.2, -1.5), mats.glass_dark_mat, Vector3.ZERO, false, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				_add_box(node, Vector3(0.14, 1.2, 1.8), Vector3(bx - (depth_x * 0.5 + 0.02) * side_sign, 5.2, 1.8), mats.glass_dark_mat, Vector3.ZERO, false, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

			# Shop fascia signboard
			var sign_x: float = bx - (depth_x * 0.5 + 0.25) * side_sign
			_add_box(node, Vector3(0.18, 0.78, width_z - 1.4), Vector3(sign_x, 3.35, 0.0), awn_mat, Vector3.ZERO, false, 260.0)
			_add_sign_label(
				node, shop_names[idx % shop_names.size()],
				Vector3(sign_x - 0.14 * side_sign, 3.35, 0.0),
				Vector3(0.0, -90.0 * side_sign, 0.0),
				0.0082, Color(1.0, 0.96, 0.85), 26, 4
			)

		cur_s += width_z + 1.8
		idx += 1


func build_speed_breaker(parent: Node3D, s_pos: float) -> void:
	var root: Node3D = Node3D.new()
	root.transform = route.get_transform(s_pos, 0.0, 0.02, true)
	parent.add_child(root)

	# Authentic Indian yellow-black painted rumble speed bump (gently sloped for 6-wheel bus!)
	for k: int in range(8):
		var x: float = -7.3 + float(k) * 2.08
		var mat: Material = mats.speed_breaker_yellow_mat if (k % 2 == 0) else mats.curb_black_mat
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(2.04, 0.09, 1.35)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(x, 0.02, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 180.0
		root.add_child(mi)


func _add_passenger_figure(parent: Node3D, pos: Vector3, variant: int) -> void:
	var shirt_colors: Array[Color] = [
		Color(0.82, 0.24, 0.18),
		Color(0.18, 0.42, 0.72),
		Color(0.92, 0.72, 0.18),
		Color(0.24, 0.56, 0.34),
	]
	var shirt_mat: StandardMaterial3D = StandardMaterial3D.new()
	shirt_mat.albedo_color = shirt_colors[variant % shirt_colors.size()]
	shirt_mat.roughness = 0.85
	var pant_mat: StandardMaterial3D = StandardMaterial3D.new()
	pant_mat.albedo_color = Color(0.14, 0.16, 0.22)
	pant_mat.roughness = 0.90
	var skin_mat: StandardMaterial3D = StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.56, 0.38, 0.26)
	skin_mat.roughness = 0.78

	_add_cyl(parent, 0.11, 0.13, 0.78, pos + Vector3(0.0, 0.39, 0.0), pant_mat, 6, Vector3.ZERO, 120.0)
	_add_cyl(parent, 0.17, 0.14, 0.62, pos + Vector3(0.0, 1.08, 0.0), shirt_mat, 6, Vector3.ZERO, 120.0)
	var head: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	sm.radial_segments = 6
	sm.rings = 4
	head.mesh = sm
	head.material_override = skin_mat
	head.position = pos + Vector3(0.0, 1.52, 0.0)
	head.visibility_range_end = 120.0
	parent.add_child(head)
