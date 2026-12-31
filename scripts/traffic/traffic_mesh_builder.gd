class_name TrafficMeshBuilder
extends RefCounted

# Builds diverse, realistic procedural Indian traffic vehicles facing +Z:
# - CAR (modern Indian sedan/hatchback)
# - TRUCK (classic colorful decorated Tata-style Indian cargo truck)
# - AUTO_RICKSHAW (iconic yellow-green 3-wheeler auto)
# - BUS (state/private intercity coach)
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

	var custom: Node3D = AssetLoader.load_model_instance("traffic/" + override_name)
	if custom != null:
		return custom

	var root: Node3D = Node3D.new()
	var hl_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.95, 0.80), 2.2)
	var tl_mat: StandardMaterial3D = mats.make_emissive(Color(1.0, 0.08, 0.05), 1.8)

	match vtype:
		VehicleType.CAR:
			var colors: Array[Color] = [
				Color(0.88, 0.89, 0.90),
				Color(0.14, 0.24, 0.42),
				Color(0.56, 0.12, 0.12),
				Color(0.32, 0.34, 0.36),
			]
			var paint: StandardMaterial3D = mats.make_painted_metal(colors[variant % colors.size()], 0.22, 0.62)
			_box(root, Vector3(1.78, 0.58, 4.22), Vector3(0.0, 0.62, 0.0), paint)
			_box(root, Vector3(1.54, 0.54, 2.25), Vector3(0.0, 1.15, -0.18), paint)
			_box(root, Vector3(1.50, 0.42, 0.06), Vector3(0.0, 1.14, 0.96), mats.glass_dark_mat, Vector3(-16.0, 0.0, 0.0))
			_box(root, Vector3(1.48, 0.40, 0.06), Vector3(0.0, 1.14, -1.32), mats.glass_dark_mat, Vector3(16.0, 0.0, 0.0))
			_box(root, Vector3(1.56, 0.38, 1.75), Vector3(0.0, 1.14, -0.18), mats.glass_dark_mat)
			_add_wheels(root, [Vector3(0.84, 0.34, 1.32), Vector3(-0.84, 0.34, 1.32), Vector3(0.84, 0.34, -1.32), Vector3(-0.84, 0.34, -1.32)], 0.34, 0.20, mats)
			for sx: float in [-0.64, 0.64]:
				_box(root, Vector3(0.30, 0.16, 0.08), Vector3(sx, 0.68, 2.12), hl_mat)
				_box(root, Vector3(0.32, 0.16, 0.08), Vector3(sx, 0.68, -2.12), tl_mat)

		VehicleType.TRUCK:
			# Authentic colorful Indian highway cargo truck
			var cab_colors: Array[Color] = [
				Color(0.84, 0.52, 0.08),
				Color(0.76, 0.18, 0.12),
				Color(0.14, 0.42, 0.26),
				Color(0.18, 0.38, 0.68),
			]
			var cab_mat: StandardMaterial3D = mats.make_painted_metal(cab_colors[variant % cab_colors.size()], 0.36, 0.32)
			var cargo_mat: StandardMaterial3D = mats.make_painted_metal(Color(0.18, 0.38, 0.56) if variant % 2 == 0 else Color(0.68, 0.24, 0.16), 0.55, 0.20)
			var tarp_mat: StandardMaterial3D = mats.awning_mats[variant % mats.awning_mats.size()]
			# Steel ladder chassis
			_box(root, Vector3(2.15, 0.30, 8.0), Vector3(0.0, 0.72, 0.0), mats.dark_metal_mat)
			# Cab & iconic high decorative crown
			_box(root, Vector3(2.34, 1.95, 2.05), Vector3(0.0, 1.84, 2.95), cab_mat)
			_box(root, Vector3(2.38, 0.52, 0.85), Vector3(0.0, 2.98, 3.25), mats.curb_yellow_mat)
			_box(root, Vector3(2.04, 0.72, 0.08), Vector3(0.0, 2.22, 3.98), mats.glass_dark_mat)
			# Rear wooden/painted cargo body + canvas tarp dome
			_box(root, Vector3(2.42, 1.78, 5.75), Vector3(0.0, 1.76, -1.12), cargo_mat)
			_box(root, Vector3(2.40, 0.78, 5.65), Vector3(0.0, 2.98, -1.12), tarp_mat)
			# Front & Rear decorative trim stripe
			_box(root, Vector3(2.44, 0.20, 5.78), Vector3(0.0, 1.32, -1.12), mats.curb_yellow_mat)
			_add_wheels(root, [Vector3(1.06, 0.48, 2.65), Vector3(-1.06, 0.48, 2.65), Vector3(1.06, 0.48, -1.45), Vector3(-1.06, 0.48, -1.45), Vector3(1.06, 0.48, -2.75), Vector3(-1.06, 0.48, -2.75)], 0.48, 0.28, mats)
			for sx: float in [-0.88, 0.88]:
				_box(root, Vector3(0.32, 0.22, 0.08), Vector3(sx, 1.15, 3.98), hl_mat)
				_box(root, Vector3(0.32, 0.20, 0.08), Vector3(sx, 1.05, -4.02), tl_mat)

		VehicleType.AUTO_RICKSHAW:
			# Iconic Indian green-and-yellow 3-wheel auto-rickshaw
			var auto_green: StandardMaterial3D = mats.make_painted_metal(Color(0.06, 0.42, 0.18), 0.34, 0.28)
			var auto_yellow: StandardMaterial3D = mats.make_painted_metal(Color(0.95, 0.76, 0.06), 0.32, 0.24)
			_box(root, Vector3(1.26, 0.68, 2.58), Vector3(0.0, 0.56, 0.0), auto_green)
			_box(root, Vector3(1.26, 0.24, 2.58), Vector3(0.0, 0.96, 0.0), auto_yellow)
			_box(root, Vector3(1.24, 0.66, 2.02), Vector3(0.0, 1.38, -0.18), mats.dark_metal_mat)
			_box(root, Vector3(1.12, 0.52, 0.06), Vector3(0.0, 1.24, 0.94), mats.glass_windshield_mat, Vector3(-12.0, 0.0, 0.0))
			_add_wheels(root, [Vector3(0.0, 0.24, 1.05), Vector3(0.56, 0.24, -0.88), Vector3(-0.56, 0.24, -0.88)], 0.24, 0.14, mats)
			_box(root, Vector3(0.24, 0.18, 0.08), Vector3(0.0, 0.72, 1.32), hl_mat)
			for sx: float in [-0.46, 0.46]:
				_box(root, Vector3(0.18, 0.12, 0.08), Vector3(sx, 0.64, -1.30), tl_mat)

		VehicleType.BUS:
			var bus_colors: Array[Color] = [
				Color(0.10, 0.38, 0.66),
				Color(0.72, 0.18, 0.14),
				Color(0.16, 0.48, 0.28),
			]
			var bp: StandardMaterial3D = mats.make_painted_metal(bus_colors[variant % bus_colors.size()], 0.28, 0.42)
			_box(root, Vector3(2.44, 2.38, 10.4), Vector3(0.0, 1.92, 0.0), bp)
			_box(root, Vector3(2.48, 0.95, 9.6), Vector3(0.0, 2.26, 0.0), mats.glass_dark_mat)
			_box(root, Vector3(2.26, 0.98, 0.08), Vector3(0.0, 2.26, 5.22), mats.glass_dark_mat)
			_box(root, Vector3(2.46, 0.20, 10.45), Vector3(0.0, 1.50, 0.0), mats.curb_yellow_mat)
			_add_wheels(root, [Vector3(1.08, 0.50, 3.25), Vector3(-1.08, 0.50, 3.25), Vector3(1.08, 0.50, -2.85), Vector3(-1.08, 0.50, -2.85)], 0.50, 0.26, mats)
			for sx: float in [-0.88, 0.88]:
				_box(root, Vector3(0.36, 0.20, 0.08), Vector3(sx, 1.05, 5.22), hl_mat)
				_box(root, Vector3(0.36, 0.20, 0.08), Vector3(sx, 1.05, -5.22), tl_mat)

	return root


static func _add_wheels(parent: Node3D, positions: Array[Vector3], radius: float, width: float, mats: PBRMaterialLibrary) -> void:
	var tm: CylinderMesh = CylinderMesh.new()
	tm.top_radius = radius
	tm.bottom_radius = radius
	tm.height = width
	tm.radial_segments = 12
	for pos: Vector3 in positions:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = mats.rubber_mat
		mi.position = pos
		mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		mi.visibility_range_end = 180.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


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
