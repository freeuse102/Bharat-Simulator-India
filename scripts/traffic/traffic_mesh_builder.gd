class_name TrafficMeshBuilder
extends RefCounted

# Detailed beveled multi-part Indian traffic vehicles facing +Z:
# - Clear-coat metallic-flake paints & grime shaders
# - Rounded roofs/cabins, chrome bumpers, detailed rims
# - Grounded Contact AO shadow quad beneath every vehicle
# - Volumetric additive headlight beam cones
# Auto-loads plug-and-play .glb overrides from res://assets/models/traffic/.

enum VehicleType { CAR, TRUCK, AUTO_RICKSHAW, BUS }


static func get_vehicle_dims(vtype: VehicleType) -> Vector3:
	match vtype:
		VehicleType.CAR:
			return Vector3(1.82, 1.48, 4.30)
		VehicleType.TRUCK:
			return Vector3(2.44, 3.35, 8.20)
		VehicleType.AUTO_RICKSHAW:
			return Vector3(1.32, 1.72, 2.75)
		VehicleType.BUS:
			return Vector3(2.48, 3.25, 10.6)
	return Vector3(2.0, 1.6, 4.5)


static func build_vehicle_mesh(vtype: VehicleType, mats: PBRMaterialLibrary, variant: int = 0) -> Node3D:
	var override_name: String = "car.glb"
	match vtype:
		VehicleType.TRUCK: override_name = "truck.glb"
		VehicleType.AUTO_RICKSHAW: override_name = "auto_rickshaw.glb"
		VehicleType.BUS: override_name = "bus.glb"

	var root: Node3D = Node3D.new()
	var d: Vector3 = get_vehicle_dims(vtype)
	# Soft Contact AO quad prevents any floating look on all GPUs
	root.add_child(mats.make_contact_ao_quad(d.x * 1.45, d.z * 1.18, 0.04))

	var custom: Node3D = AssetLoader.load_model_instance("traffic/" + override_name)
	if custom != null:
		root.add_child(custom)
		return root

	var hl_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.94, 0.78), 2.8)
	var tl_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.08, 0.05), 2.2)

	match vtype:
		VehicleType.CAR:
			var colors: Array[Color] = [
				Color(0.90, 0.91, 0.92),
				Color(0.14, 0.25, 0.44),
				Color(0.58, 0.12, 0.13),
				Color(0.32, 0.34, 0.37),
			]
			var paint: StandardMaterial3D = mats.make_painted_metal(colors[variant % colors.size()], 0.16, 0.68)
			_box(root, Vector3(1.76, 0.50, 4.10), Vector3(0.0, 0.62, 0.0), paint)
			_cyl(root, 0.20, 0.20, 1.72, Vector3(0.0, 0.68, 2.02), paint, 10, Vector3(0.0, 0.0, 90.0))
			_cyl(root, 0.18, 0.18, 1.72, Vector3(0.0, 0.68, -2.02), paint, 10, Vector3(0.0, 0.0, 90.0))
			_box(root, Vector3(1.50, 0.48, 2.15), Vector3(0.0, 1.14, -0.18), paint)
			for sx: float in [-0.74, 0.74]:
				_cyl(root, 0.12, 0.12, 2.12, Vector3(sx, 1.32, -0.18), paint, 10, Vector3(90.0, 0.0, 0.0))
			_box(root, Vector3(1.46, 0.42, 0.06), Vector3(0.0, 1.14, 0.94), mats.glass_dark_mat, Vector3(-18.0, 0.0, 0.0))
			_box(root, Vector3(1.44, 0.40, 0.06), Vector3(0.0, 1.14, -1.30), mats.glass_dark_mat, Vector3(18.0, 0.0, 0.0))
			_box(root, Vector3(1.52, 0.36, 1.70), Vector3(0.0, 1.14, -0.18), mats.glass_dark_mat)
			_add_wheels(root, [Vector3(0.84, 0.34, 1.32), Vector3(-0.84, 0.34, 1.32), Vector3(0.84, 0.34, -1.32), Vector3(-0.84, 0.34, -1.32)], 0.34, 0.21, mats)
			for sx: float in [-0.62, 0.62]:
				_box(root, Vector3(0.30, 0.14, 0.08), Vector3(sx, 0.68, 2.16), hl_mat)
				_box(root, Vector3(0.32, 0.14, 0.08), Vector3(sx, 0.68, -2.14), tl_mat)
				var bc: MeshInstance3D = mats.make_headlight_beam_cone(9.5, 1.45, true)
				bc.position = Vector3(sx, 0.64, 6.8)
				bc.rotation_degrees = Vector3(-94.0, 0.0, 0.0)
				root.add_child(bc)

		VehicleType.TRUCK:
			var cab_colors: Array[Color] = [
				Color(0.86, 0.52, 0.08),
				Color(0.76, 0.16, 0.12),
				Color(0.14, 0.42, 0.26),
				Color(0.18, 0.38, 0.68),
			]
			var cab_mat: ShaderMaterial = mats.make_vehicle_grime_paint(cab_colors[variant % cab_colors.size()], 0.42)
			var cargo_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.18, 0.38, 0.56) if variant % 2 == 0 else Color(0.68, 0.24, 0.16), 0.44, 0.28, 0.25)
			var tarp_mat: StandardMaterial3D = mats.awning_mats[variant % mats.awning_mats.size()]
			_box(root, Vector3(2.14, 0.28, 7.95), Vector3(0.0, 0.72, 0.0), mats.dark_metal_mat)
			_box(root, Vector3(2.32, 1.92, 2.02), Vector3(0.0, 1.82, 2.95), cab_mat)
			_cyl(root, 0.16, 0.16, 2.30, Vector3(0.0, 2.78, 3.84), cab_mat, 10, Vector3(0.0, 0.0, 90.0))
			_box(root, Vector3(2.36, 0.48, 0.85), Vector3(0.0, 2.98, 3.22), mats.curb_yellow_mat)
			_box(root, Vector3(2.04, 0.72, 0.08), Vector3(0.0, 2.22, 3.98), mats.glass_dark_mat)
			# Chrome front bullbar
			_cyl(root, 0.035, 0.035, 2.22, Vector3(0.0, 0.92, 4.10), mats.chrome_mat, 8, Vector3(0.0, 0.0, 90.0))
			# Cargo body & curved canvas tarp roof
			_box(root, Vector3(2.40, 1.72, 5.72), Vector3(0.0, 1.74, -1.12), cargo_mat)
			_cyl(root, 1.18, 1.18, 5.66, Vector3(0.0, 2.66, -1.12), tarp_mat, 14, Vector3(90.0, 0.0, 0.0))
			_box(root, Vector3(2.44, 0.18, 5.78), Vector3(0.0, 1.30, -1.12), mats.curb_yellow_mat)
			_add_wheels(root, [Vector3(1.06, 0.48, 2.65), Vector3(-1.06, 0.48, 2.65), Vector3(1.06, 0.48, -1.45), Vector3(-1.06, 0.48, -1.45), Vector3(1.06, 0.48, -2.75), Vector3(-1.06, 0.48, -2.75)], 0.48, 0.28, mats)
			for sx: float in [-0.88, 0.88]:
				_box(root, Vector3(0.32, 0.22, 0.08), Vector3(sx, 1.15, 3.98), hl_mat)
				_box(root, Vector3(0.32, 0.20, 0.08), Vector3(sx, 1.05, -4.02), tl_mat)
				var bc: MeshInstance3D = mats.make_headlight_beam_cone(11.0, 1.65, true)
				bc.position = Vector3(sx, 1.08, 9.4)
				bc.rotation_degrees = Vector3(-94.0, 0.0, 0.0)
				root.add_child(bc)

		VehicleType.AUTO_RICKSHAW:
			var auto_green: StandardMaterial3D = mats.make_painted_metal(Color(0.06, 0.44, 0.18), 0.26, 0.34)
			var auto_yellow: StandardMaterial3D = mats.make_painted_metal(Color(0.95, 0.76, 0.06), 0.24, 0.28)
			_box(root, Vector3(1.24, 0.64, 2.48), Vector3(0.0, 0.56, 0.0), auto_green)
			_box(root, Vector3(1.24, 0.22, 2.48), Vector3(0.0, 0.94, 0.0), auto_yellow)
			_cyl(root, 0.62, 0.62, 2.02, Vector3(0.0, 1.48, -0.18), mats.dark_metal_mat, 12, Vector3(90.0, 0.0, 0.0))
			_box(root, Vector3(1.12, 0.50, 0.06), Vector3(0.0, 1.24, 0.92), mats.glass_windshield_mat, Vector3(-12.0, 0.0, 0.0))
			_add_wheels(root, [Vector3(0.0, 0.24, 1.05), Vector3(0.56, 0.24, -0.88), Vector3(-0.56, 0.24, -0.88)], 0.24, 0.14, mats)
			_box(root, Vector3(0.24, 0.18, 0.08), Vector3(0.0, 0.72, 1.28), hl_mat)
			for sx: float in [-0.46, 0.46]:
				_box(root, Vector3(0.18, 0.12, 0.08), Vector3(sx, 0.64, -1.26), tl_mat)

		VehicleType.BUS:
			var bus_colors: Array[Color] = [
				Color(0.10, 0.38, 0.66),
				Color(0.72, 0.18, 0.14),
				Color(0.16, 0.48, 0.28),
			]
			var bp: ShaderMaterial = mats.make_vehicle_grime_paint(bus_colors[variant % bus_colors.size()], 0.48)
			_box(root, Vector3(2.40, 2.30, 10.2), Vector3(0.0, 1.90, 0.0), bp)
			for sx: float in [-1.10, 1.10]:
				_cyl(root, 0.18, 0.18, 10.2, Vector3(sx, 3.04, 0.0), mats.make_painted_metal(bus_colors[variant % bus_colors.size()], 0.2, 0.4), 10, Vector3(90.0, 0.0, 0.0))
			_box(root, Vector3(2.44, 0.94, 9.4), Vector3(0.0, 2.26, 0.0), mats.glass_dark_mat)
			_box(root, Vector3(2.24, 0.96, 0.08), Vector3(0.0, 2.26, 5.14), mats.glass_dark_mat)
			_box(root, Vector3(2.46, 0.20, 10.25), Vector3(0.0, 1.50, 0.0), mats.curb_yellow_mat)
			_add_wheels(root, [Vector3(1.08, 0.50, 3.25), Vector3(-1.08, 0.50, 3.25), Vector3(1.08, 0.50, -2.85), Vector3(-1.08, 0.50, -2.85)], 0.50, 0.26, mats)
			for sx: float in [-0.88, 0.88]:
				_box(root, Vector3(0.36, 0.20, 0.08), Vector3(sx, 1.05, 5.14), hl_mat)
				_box(root, Vector3(0.36, 0.20, 0.08), Vector3(sx, 1.05, -5.14), tl_mat)
				var bc: MeshInstance3D = mats.make_headlight_beam_cone(12.0, 1.85, false)
				bc.position = Vector3(sx, 1.02, 11.1)
				bc.rotation_degrees = Vector3(-94.0, 0.0, 0.0)
				root.add_child(bc)

	return root


static func _add_wheels(parent: Node3D, positions: Array[Vector3], radius: float, width: float, mats: PBRMaterialLibrary) -> void:
	var tm: CylinderMesh = CylinderMesh.new()
	tm.top_radius = radius
	tm.bottom_radius = radius
	tm.height = width
	tm.radial_segments = 14
	var rm: CylinderMesh = CylinderMesh.new()
	rm.top_radius = radius * 0.56
	rm.bottom_radius = radius * 0.56
	rm.height = width + 0.02
	rm.radial_segments = 10
	for pos: Vector3 in positions:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = mats.rubber_mat
		mi.position = pos
		mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		mi.visibility_range_end = 180.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

		var ri: MeshInstance3D = MeshInstance3D.new()
		ri.mesh = rm
		ri.material_override = mats.chrome_mat
		ri.position = pos
		ri.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		ri.visibility_range_end = 140.0
		ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(ri)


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
	mi.visibility_range_end = 260.0
	mi.visibility_range_end_margin = 20.0
	parent.add_child(mi)
	return mi


static func _cyl(
	parent: Node3D,
	top_r: float,
	bot_r: float,
	height: float,
	pos: Vector3,
	mat: Material,
	segs: int = 10,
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
	mi.visibility_range_end = 240.0
	parent.add_child(mi)
	return mi
