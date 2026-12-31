class_name RouteChunkManager
extends Node3D

# Streams 120m modular Indian highway chunks dynamically ahead of the player
# and cleanly frees chunks behind to keep RAM usage minimal on Android.
# Uses MultiMeshInstance3D for repetitive props (trees, bushes, delineators,
# median barriers, electric poles) and Visibility Range (HLOD) for 60 FPS mobile perf.

const CHUNKS_BEHIND: int = 2
const CHUNKS_AHEAD: int = 5
const ROAD_SEGMENTS_PER_CHUNK: int = 12
const TERRAIN_HALF_WIDTH: float = 155.0

var route: RouteData
var mats: PBRMaterialLibrary
var landmarks: LandmarkBuilder

var _loaded_chunks: Dictionary = {} # int -> Node3D
var _last_center_chunk: int = -999
var _tree_trunk_mesh: CylinderMesh
var _tree_crown_mesh: SphereMesh
var _bush_mesh: SphereMesh
var _post_mesh: BoxMesh
var _wire_mat: StandardMaterial3D


func setup(route_data: RouteData, material_lib: PBRMaterialLibrary) -> void:
	route = route_data
	mats = material_lib
	landmarks = LandmarkBuilder.new(mats, route)
	_prepare_shared_meshes()
	_build_horizon_floor()
	_update_streaming(0.0)


func _prepare_shared_meshes() -> void:
	_tree_trunk_mesh = CylinderMesh.new()
	_tree_trunk_mesh.top_radius = 0.24
	_tree_trunk_mesh.bottom_radius = 0.44
	_tree_trunk_mesh.height = 4.6
	_tree_trunk_mesh.radial_segments = 7

	_tree_crown_mesh = SphereMesh.new()
	_tree_crown_mesh.radius = 3.2
	_tree_crown_mesh.height = 4.4
	_tree_crown_mesh.radial_segments = 9
	_tree_crown_mesh.rings = 5

	_bush_mesh = SphereMesh.new()
	_bush_mesh.radius = 1.25
	_bush_mesh.height = 1.35
	_bush_mesh.radial_segments = 7
	_bush_mesh.rings = 4

	_post_mesh = BoxMesh.new()
	_post_mesh.size = Vector3(0.16, 1.05, 0.16)

	_wire_mat = StandardMaterial3D.new()
	_wire_mat.albedo_color = Color(0.06, 0.06, 0.07)
	_wire_mat.roughness = 0.7


func _build_horizon_floor() -> void:
	# Distant continuous ground plane safely below terrain shoulders to prevent void leaks
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "HorizonBase"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(1800.0, 4800.0)
	mi.mesh = plane
	mi.material_override = mats.terrain_mat
	mi.position = Vector3(0.0, -7.5, route.TOTAL_LENGTH * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _process(_delta: float) -> void:
	if route == null:
		return
	_update_streaming(GameState.route_distance)


func _update_streaming(player_s: float) -> void:
	var center: int = route.get_chunk_index(player_s)
	if center == _last_center_chunk:
		return
	_last_center_chunk = center

	var min_c: int = maxi(0, center - CHUNKS_BEHIND)
	var max_c: int = mini(RouteData.NUM_CHUNKS - 1, center + CHUNKS_AHEAD)

	# Unload distant chunks behind/far ahead
	var to_remove: Array[int] = []
	for key: Variant in _loaded_chunks.keys():
		var cid: int = int(key)
		if cid < min_c or cid > max_c:
			to_remove.append(cid)
	for cid: int in to_remove:
		var node: Node3D = _loaded_chunks[cid] as Node3D
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
		_loaded_chunks.erase(cid)

	# Load needed chunks
	for cid: int in range(min_c, max_c + 1):
		if not _loaded_chunks.has(cid):
			var chunk: Node3D = _build_chunk(cid)
			add_child(chunk)
			_loaded_chunks[cid] = chunk


func _build_chunk(chunk_id: int) -> Node3D:
	var chunk: Node3D = Node3D.new()
	chunk.name = "Chunk_%02d" % chunk_id
	var s_start: float = float(chunk_id) * RouteData.CHUNK_LENGTH
	var s_end: float = s_start + RouteData.CHUNK_LENGTH
	var mid_zone: RouteData.ZoneType = route.get_zone((s_start + s_end) * 0.5)

	_build_road_and_terrain_mesh(chunk, s_start, s_end)
	_build_median_and_guardrails(chunk, s_start, s_end, mid_zone)
	_build_electric_poles_and_wires(chunk, s_start, s_end, mid_zone)
	_build_foliage_multimesh(chunk, chunk_id, s_start, s_end, mid_zone)

	# Zone-specific authentic Indian landmarks
	if chunk_id == 0:
		landmarks.build_bus_terminal(chunk, 36.0, "JAIPUR ISBT  •  NH-48", 1.0)
	if chunk_id == 29:
		landmarks.build_bus_terminal(chunk, 3450.0, "AJMER GATE BUS STAND", 1.0)

	# Bus Stop shelters
	for i: int in range(route.stops.size()):
		var st: Dictionary = route.stops[i]
		var st_s: float = float(st["s"])
		if st_s >= s_start and st_s < s_end and i > 0 and i < route.stops.size() - 1:
			landmarks.build_bus_stop(chunk, st_s, str(st["name"]))

	# Highway overhead green direction gantries
	if chunk_id == 3:
		landmarks.build_highway_gantry(chunk, 410.0, "JAIPUR  →   AJMER 178 KM   •   TOLL 1 KM")
	elif chunk_id == 9:
		landmarks.build_highway_gantry(chunk, 1140.0, "FASTag TOLL PLAZA AHEAD   •   KEEP LEFT")
	elif chunk_id == 14:
		landmarks.build_highway_gantry(chunk, 1720.0, "SHARMA JI DHABA 150M  •  TOWN MARKET 700M")
	elif chunk_id == 20:
		landmarks.build_highway_gantry(chunk, 2440.0, "TOWN MARKET AREA  •  SPEED LIMIT 40 KM/H")

	# FASTag Toll Plaza (s = 1400m inside chunk 11)
	if s_start <= RouteData.TOLL_CENTER_S and RouteData.TOLL_CENTER_S < s_end:
		landmarks.build_toll_plaza(chunk, RouteData.TOLL_CENTER_S)

	# Sharma Ji Roadside Dhaba (s = 1860m inside chunk 15)
	if s_start <= RouteData.DHABA_CENTER_S and RouteData.DHABA_CENTER_S < s_end:
		landmarks.build_dhaba(chunk, RouteData.DHABA_CENTER_S)

	# Town / Village Market Shopfront Rows (2400 - 3300m)
	if mid_zone == RouteData.ZoneType.TOWN:
		landmarks.build_shopfront_row(chunk, s_start + 4.0, s_end - 4.0, 1.0, chunk_id * 13)
		landmarks.build_shopfront_row(chunk, s_start + 6.0, s_end - 4.0, -1.0, chunk_id * 19 + 5)

	# Kilometer milestones every 2 chunks (240m)
	if chunk_id > 0 and chunk_id % 2 == 0 and mid_zone != RouteData.ZoneType.TOLL:
		var km_rem: int = maxi(1, 180 - chunk_id * 2)
		landmarks.build_km_milestone(chunk, s_start + 60.0, "NH-48\n%d KM" % km_rem)

	# Speed breakers
	for i: int in range(route.speed_breaker_positions.size()):
		var sb_s: float = route.speed_breaker_positions[i]
		if sb_s >= s_start and sb_s < s_end:
			landmarks.build_speed_breaker(chunk, sb_s)

	return chunk


func _build_road_and_terrain_mesh(chunk: Node3D, s_start: float, s_end: float) -> void:
	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var terr_st: SurfaceTool = SurfaceTool.new()
	terr_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step: float = (s_end - s_start) / float(ROAD_SEGMENTS_PER_CHUNK)
	var half_r: float = RouteData.HALF_ROAD

	for i: int in range(ROAD_SEGMENTS_PER_CHUNK):
		var s0: float = s_start + float(i) * step
		var s1: float = s0 + step

		var p0: Vector3 = route.get_point(s0)
		var p1: Vector3 = route.get_point(s1)
		var l0: Vector3 = route.get_left(s0)
		var l1: Vector3 = route.get_left(s1)
		var up0: Vector3 = route.get_road_basis(s0).y
		var up1: Vector3 = route.get_road_basis(s1).y

		# Road ribbon vertices (-half_r = right, +half_r = left)
		var r0_r: Vector3 = p0 - l0 * half_r
		var r0_l: Vector3 = p0 + l0 * half_r
		var r1_r: Vector3 = p1 - l1 * half_r
		var r1_l: Vector3 = p1 + l1 * half_r

		_add_quad(road_st, r0_r, r0_l, r1_l, r1_r, up0, up1, Vector2(0.0, s0), Vector2(1.0, s0), Vector2(1.0, s1), Vector2(0.0, s1))

		# Left & Right Terrain verge + rolling outer hills
		for side: float in [-1.0, 1.0]:
			var inner0: Vector3 = p0 + l0 * (half_r * side) - Vector3.UP * 0.04
			var inner1: Vector3 = p1 + l1 * (half_r * side) - Vector3.UP * 0.04

			var sh0: Vector3 = p0 + l0 * ((half_r + 14.0) * side) - Vector3.UP * 0.22
			var sh1: Vector3 = p1 + l1 * ((half_r + 14.0) * side) - Vector3.UP * 0.22

			var hill_h0: float = _hill_height(s0, side)
			var hill_h1: float = _hill_height(s1, side)
			var mid0: Vector3 = p0 + l0 * ((half_r + 58.0) * side) + Vector3.UP * (hill_h0 * 0.45)
			var mid1: Vector3 = p1 + l1 * ((half_r + 58.0) * side) + Vector3.UP * (hill_h1 * 0.45)

			var far0: Vector3 = p0 + l0 * (TERRAIN_HALF_WIDTH * side) + Vector3.UP * hill_h0
			var far1: Vector3 = p1 + l1 * (TERRAIN_HALF_WIDTH * side) + Vector3.UP * hill_h1

			if side > 0.0:
				_add_quad(terr_st, inner0, sh0, sh1, inner1, Vector3.UP, Vector3.UP, Vector2(0, s0 * 0.1), Vector2(1, s0 * 0.1), Vector2(1, s1 * 0.1), Vector2(0, s1 * 0.1))
				_add_quad(terr_st, sh0, mid0, mid1, sh1, Vector3.UP, Vector3.UP, Vector2(1, s0 * 0.1), Vector2(4, s0 * 0.1), Vector2(4, s1 * 0.1), Vector2(1, s1 * 0.1))
				_add_quad(terr_st, mid0, far0, far1, mid1, Vector3.UP, Vector3.UP, Vector2(4, s0 * 0.1), Vector2(9, s0 * 0.1), Vector2(9, s1 * 0.1), Vector2(4, s1 * 0.1))
			else:
				_add_quad(terr_st, sh0, inner0, inner1, sh1, Vector3.UP, Vector3.UP, Vector2(0, s0 * 0.1), Vector2(1, s0 * 0.1), Vector2(1, s1 * 0.1), Vector2(0, s1 * 0.1))
				_add_quad(terr_st, mid0, sh0, sh1, mid1, Vector3.UP, Vector3.UP, Vector2(1, s0 * 0.1), Vector2(4, s0 * 0.1), Vector2(4, s1 * 0.1), Vector2(1, s1 * 0.1))
				_add_quad(terr_st, far0, mid0, mid1, far1, Vector3.UP, Vector3.UP, Vector2(4, s0 * 0.1), Vector2(9, s0 * 0.1), Vector2(9, s1 * 0.1), Vector2(4, s1 * 0.1))

	road_st.generate_tangents()
	var road_mesh: ArrayMesh = road_st.commit()
	var road_mi: MeshInstance3D = MeshInstance3D.new()
	road_mi.name = "RoadMesh"
	road_mi.mesh = road_mesh
	road_mi.material_override = mats.asphalt_mat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(road_mi)

	# Road physics collision
	var road_body: StaticBody3D = StaticBody3D.new()
	road_body.collision_layer = 1
	road_body.collision_mask = 0
	var road_col: CollisionShape3D = CollisionShape3D.new()
	road_col.shape = road_mesh.create_trimesh_shape()
	road_body.add_child(road_col)
	chunk.add_child(road_body)

	terr_st.generate_normals()
	var terr_mesh: ArrayMesh = terr_st.commit()
	var terr_mi: MeshInstance3D = MeshInstance3D.new()
	terr_mi.name = "TerrainMesh"
	terr_mi.mesh = terr_mesh
	terr_mi.material_override = mats.terrain_mat
	terr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(terr_mi)


func _hill_height(s: float, side: float) -> float:
	var base: float = sin(s * 0.0085 + side * 1.4) * 8.5 + cos(s * 0.017 - side * 0.8) * 5.0 + 7.5
	# Keep flat near town, terminal, dhaba
	if s < 280.0 or (s > 1760.0 and s < 1960.0) or (s > 2360.0 and s < 3320.0):
		base *= 0.28
	return maxf(base, 0.2)


func _add_quad(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	na: Vector3, nb: Vector3,
	ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2
) -> void:
	# Godot 4 uses clockwise front-face winding: a(right,s0), b(left,s0), c(left,s1), d(right,s1)
	# (b-a) x (c-a) = (+18,0,0) x (+18,0,+10) = (0,-180,0) -> CW normal faces UP (+Y)
	st.set_normal(na); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(na); st.set_uv(ub); st.add_vertex(b)
	st.set_normal(nb); st.set_uv(uc); st.add_vertex(c)

	st.set_normal(na); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(nb); st.set_uv(uc); st.add_vertex(c)
	st.set_normal(nb); st.set_uv(ud); st.add_vertex(d)


func _build_median_and_guardrails(chunk: Node3D, s_start: float, s_end: float, zone: RouteData.ZoneType) -> void:
	var skip_median: bool = (zone == RouteData.ZoneType.TOLL or zone == RouteData.ZoneType.TERMINAL or zone == RouteData.ZoneType.DEST_TERMINAL)
	var step: float = 10.0
	var count: int = int((s_end - s_start) / step)

	if not skip_median:
		var mm_bar: MultiMesh = MultiMesh.new()
		mm_bar.transform_format = MultiMesh.TRANSFORM_3D
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.62, 0.82, 9.7)
		mm_bar.mesh = bm
		mm_bar.instance_count = count

		var mm_cap: MultiMesh = MultiMesh.new()
		mm_cap.transform_format = MultiMesh.TRANSFORM_3D
		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(0.68, 0.16, 4.6)
		mm_cap.mesh = cm
		mm_cap.instance_count = count

		for i: int in range(count):
			var s_mid: float = s_start + (float(i) + 0.5) * step
			var xf: Transform3D = route.get_transform(s_mid, 0.0, 0.41, true)
			mm_bar.set_instance_transform(i, xf)
			mm_cap.set_instance_transform(i, route.get_transform(s_mid, 0.0, 0.86, true))

			# Single lightweight barrier collision block per segment
			var col_body: StaticBody3D = StaticBody3D.new()
			col_body.collision_layer = 1
			col_body.collision_mask = 0
			col_body.transform = xf
			var cs: CollisionShape3D = CollisionShape3D.new()
			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(0.62, 0.9, 9.8)
			cs.shape = shape
			col_body.add_child(cs)
			chunk.add_child(col_body)

		var mmi_bar: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_bar.multimesh = mm_bar
		mmi_bar.material_override = mats.concrete_mat
		mmi_bar.visibility_range_end = 380.0
		mmi_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		chunk.add_child(mmi_bar)

		var mmi_cap: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_cap.multimesh = mm_cap
		mmi_cap.material_override = mats.barrier_red_mat if (int(s_start) % 240 == 0) else mats.curb_yellow_mat
		mmi_cap.visibility_range_end = 260.0
		mmi_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(mmi_cap)

	# Roadside metallic W-beam guardrails on highway stretches
	if zone == RouteData.ZoneType.HIGHWAY:
		var g_count: int = count * 2
		var mm_rail: MultiMesh = MultiMesh.new()
		mm_rail.transform_format = MultiMesh.TRANSFORM_3D
		var rm: BoxMesh = BoxMesh.new()
		rm.size = Vector3(0.14, 0.34, 9.9)
		mm_rail.mesh = rm
		mm_rail.instance_count = g_count

		var mm_post: MultiMesh = MultiMesh.new()
		mm_post.transform_format = MultiMesh.TRANSFORM_3D
		mm_post.mesh = _post_mesh
		mm_post.instance_count = g_count

		var idx: int = 0
		for i: int in range(count):
			var s_mid: float = s_start + (float(i) + 0.5) * step
			for side: float in [-1.0, 1.0]:
				var gx: float = 9.55 * side
				mm_rail.set_instance_transform(idx, route.get_transform(s_mid, gx, 0.68, true))
				mm_post.set_instance_transform(idx, route.get_transform(s_mid, gx, 0.48, false))
				idx += 1

		var mmi_rail: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_rail.multimesh = mm_rail
		mmi_rail.material_override = mats.guardrail_steel_mat
		mmi_rail.visibility_range_end = 300.0
		mmi_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(mmi_rail)

		var mmi_post: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_post.multimesh = mm_post
		mmi_post.material_override = mats.dark_metal_mat
		mmi_post.visibility_range_end = 220.0
		mmi_post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(mmi_post)


func _build_electric_poles_and_wires(chunk: Node3D, s_start: float, s_end: float, zone: RouteData.ZoneType) -> void:
	var pole_step: float = 30.0
	var count: int = int((s_end - s_start) / pole_step)
	var is_town: bool = (zone == RouteData.ZoneType.TOWN)

	var mm_poles: MultiMesh = MultiMesh.new()
	mm_poles.transform_format = MultiMesh.TRANSFORM_3D
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.11
	pm.bottom_radius = 0.16
	pm.height = 8.4
	pm.radial_segments = 6
	mm_poles.mesh = pm
	mm_poles.instance_count = count * 2

	var idx: int = 0
	for i: int in range(count):
		var sp: float = s_start + (float(i) + 0.5) * pole_step
		for side: float in [-1.0, 1.0]:
			var px: float = (10.8 if not is_town else 10.6) * side
			var xf: Transform3D = route.get_transform(sp, px, 4.2, false)
			mm_poles.set_instance_transform(idx, xf)
			idx += 1

			# Streetlight arm + glowing lamp head
			var arm_xf: Transform3D = route.get_transform(sp, px - 1.3 * side, 8.15, false)
			var arm: MeshInstance3D = MeshInstance3D.new()
			var am: BoxMesh = BoxMesh.new()
			am.size = Vector3(2.8, 0.12, 0.14)
			arm.mesh = am
			arm.material_override = mats.dark_metal_mat
			arm.transform = arm_xf
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arm.visibility_range_end = 260.0
			chunk.add_child(arm)

			var bulb: MeshInstance3D = MeshInstance3D.new()
			var bm: BoxMesh = BoxMesh.new()
			bm.size = Vector3(0.55, 0.12, 0.28)
			bulb.mesh = bm
			bulb.material_override = mats.street_lamp_mat
			bulb.transform = route.get_transform(sp, px - 2.4 * side, 8.05, false)
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bulb.visibility_range_end = 240.0
			chunk.add_child(bulb)

		# Subtle catenary overhead electric wire connecting consecutive poles on right (-X)
		if i < count - 1:
			var sp_next: float = sp + pole_step
			var p_a: Vector3 = route.get_point(sp) + route.get_left(sp) * -10.8 + Vector3.UP * 8.15
			var p_b: Vector3 = route.get_point(sp_next) + route.get_left(sp_next) * -10.8 + Vector3.UP * 8.15
			var mid: Vector3 = (p_a + p_b) * 0.5 - Vector3.UP * 0.65
			var dir: Vector3 = p_b - p_a
			var w_len: float = dir.length()
			var wire: MeshInstance3D = MeshInstance3D.new()
			var wm: CylinderMesh = CylinderMesh.new()
			wm.top_radius = 0.025
			wm.bottom_radius = 0.025
			wm.height = w_len
			wm.radial_segments = 4
			wire.mesh = wm
			wire.material_override = _wire_mat
			wire.position = mid
			var basis: Basis = Basis.looking_at(dir.normalized(), Vector3.UP)
			wire.basis = basis.rotated(basis.x, PI * 0.5)
			wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wire.visibility_range_end = 180.0
			chunk.add_child(wire)

	var mmi_poles: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_poles.multimesh = mm_poles
	mmi_poles.material_override = mats.concrete_mat
	mmi_poles.visibility_range_end = 360.0
	mmi_poles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	chunk.add_child(mmi_poles)


func _build_foliage_multimesh(chunk: Node3D, chunk_id: int, s_start: float, s_end: float, zone: RouteData.ZoneType) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77700 + chunk_id * 313

	var tree_count: int = 18
	if zone == RouteData.ZoneType.TOWN:
		tree_count = 6
	elif zone == RouteData.ZoneType.TOLL or zone == RouteData.ZoneType.TERMINAL:
		tree_count = 10

	var mm_trunks: MultiMesh = MultiMesh.new()
	mm_trunks.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunks.mesh = _tree_trunk_mesh
	mm_trunks.instance_count = tree_count

	var mm_crowns: MultiMesh = MultiMesh.new()
	mm_crowns.transform_format = MultiMesh.TRANSFORM_3D
	mm_crowns.mesh = _tree_crown_mesh
	mm_crowns.instance_count = tree_count

	for i: int in range(tree_count):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var ts: float = rng.randf_range(s_start + 3.0, s_end - 3.0)
		var min_x: float = 14.5
		if zone == RouteData.ZoneType.DHABA and side > 0.0:
			min_x = 34.0
		elif zone == RouteData.ZoneType.TOWN:
			min_x = 27.0
		elif zone == RouteData.ZoneType.TOLL:
			min_x = 18.5
		elif zone == RouteData.ZoneType.TERMINAL and side > 0.0:
			min_x = 26.0
		var tx: float = rng.randf_range(min_x, 54.0) * side
		var sc: float = rng.randf_range(0.85, 1.55)
		var base_xf: Transform3D = route.get_transform(ts, tx, 2.2 * sc, false)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var trunk_b: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3(sc, sc, sc))
		mm_trunks.set_instance_transform(i, Transform3D(trunk_b, base_xf.origin))

		var crown_b: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3(sc * 1.15, sc * 0.85, sc * 1.08))
		var crown_pos: Vector3 = base_xf.origin + Vector3.UP * (3.1 * sc)
		mm_crowns.set_instance_transform(i, Transform3D(crown_b, crown_pos))

	var mmi_trunks: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_trunks.multimesh = mm_trunks
	mmi_trunks.material_override = mats.bark_mat
	mmi_trunks.visibility_range_end = 380.0
	mmi_trunks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	chunk.add_child(mmi_trunks)

	var mmi_crowns: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_crowns.multimesh = mm_crowns
	mmi_crowns.material_override = mats.foliage_banyan_mat if (chunk_id % 2 == 0) else mats.foliage_neem_mat
	mmi_crowns.visibility_range_end = 420.0
	mmi_crowns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	chunk.add_child(mmi_crowns)

	# Dense low roadside shrubs / bougainvillea clusters via MultiMesh
	var bush_count: int = 24
	var mm_bushes: MultiMesh = MultiMesh.new()
	mm_bushes.transform_format = MultiMesh.TRANSFORM_3D
	mm_bushes.mesh = _bush_mesh
	mm_bushes.instance_count = bush_count
	for i: int in range(bush_count):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var bs: float = rng.randf_range(s_start + 1.0, s_end - 1.0)
		var b_min: float = 11.4 if zone == RouteData.ZoneType.HIGHWAY else 23.0
		var bx: float = rng.randf_range(b_min, 32.0) * side
		var bsc: float = rng.randf_range(0.55, 1.35)
		var pos: Vector3 = route.get_transform(bs, bx, 0.35 * bsc, false).origin
		var bb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(bsc * 1.2, bsc * 0.72, bsc))
		mm_bushes.set_instance_transform(i, Transform3D(bb, pos))

	var mmi_bushes: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_bushes.multimesh = mm_bushes
	mmi_bushes.material_override = mats.bougainvillea_mat if (chunk_id % 4 == 1) else mats.bush_mat
	mmi_bushes.visibility_range_end = 260.0
	mmi_bushes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mmi_bushes)
