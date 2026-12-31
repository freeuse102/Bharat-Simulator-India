class_name RouteChunkManager
extends Node3D

# Streams 120m Himalayan / Western Ghats mountain gorge highway chunks:
# - High-subdivision ArrayMesh terrain with multi-octave FastNoiseLite displacement
#   (towering rock cliffs on right, deep river valley gorge & distant peaks on left)
# - Yellow-and-black Indian mountain road safety bollards & stone retaining parapet
# - Multi-layered pine/deodar mountain trees using alpha-tested foliage cards (MultiMeshInstance3D)
# - Strict remove_child + queue_free unloading to keep RAM minimal on Android

const CHUNKS_BEHIND: int = 2
const CHUNKS_AHEAD: int = 5
const ROAD_SEGMENTS_PER_CHUNK: int = 16
const TERRAIN_HALF_WIDTH: float = 195.0

var route: RouteData
var mats: PBRMaterialLibrary
var landmarks: LandmarkBuilder

var _loaded_chunks: Dictionary = {} # int -> Node3D
var _last_center_chunk: int = -999
var _noise_macro: FastNoiseLite
var _noise_ridge: FastNoiseLite
var _pine_trunk_mesh: CylinderMesh
var _pine_foliage_mesh: ArrayMesh
var _bush_mesh: ArrayMesh
var _bollard_mesh: BoxMesh
var _post_mesh: BoxMesh
var _wire_mat: StandardMaterial3D


func setup(route_data: RouteData, material_lib: PBRMaterialLibrary) -> void:
	route = route_data
	mats = material_lib
	landmarks = LandmarkBuilder.new(mats, route)
	_init_terrain_noise()
	_prepare_shared_meshes()
	_build_valley_river_and_backdrop()
	_update_streaming(0.0)


func _init_terrain_noise() -> void:
	_noise_macro = FastNoiseLite.new()
	_noise_macro.seed = 9182
	_noise_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_macro.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise_macro.fractal_octaves = 4
	_noise_macro.frequency = 0.011

	_noise_ridge = FastNoiseLite.new()
	_noise_ridge.seed = 4421
	_noise_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_noise_ridge.fractal_octaves = 3
	_noise_ridge.frequency = 0.019


func _prepare_shared_meshes() -> void:
	# Tapered Himalayan Deodar / Pine trunk
	_pine_trunk_mesh = CylinderMesh.new()
	_pine_trunk_mesh.top_radius = 0.14
	_pine_trunk_mesh.bottom_radius = 0.36
	_pine_trunk_mesh.height = 9.2
	_pine_trunk_mesh.radial_segments = 6

	# Multi-layered alpha-tested foliage cards (3 crossed tiers, zero lollipop spheres!)
	_pine_foliage_mesh = _build_pine_foliage_mesh()
	_bush_mesh = _build_crossed_bush_mesh()

	_bollard_mesh = BoxMesh.new()
	_bollard_mesh.size = Vector3(0.28, 0.88, 0.28)

	_post_mesh = BoxMesh.new()
	_post_mesh.size = Vector3(0.16, 1.05, 0.16)

	_wire_mat = StandardMaterial3D.new()
	_wire_mat.albedo_color = Color(0.06, 0.06, 0.07)
	_wire_mat.roughness = 0.7


func _build_pine_foliage_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 4 ascending tapered whorls of crossed foliage cards for realistic conifer silhouette
	var tiers: Array[Dictionary] = [
		{"y": 2.4, "h": 3.4, "r": 2.65, "planes": 3},
		{"y": 4.4, "h": 3.2, "r": 2.15, "planes": 3},
		{"y": 6.4, "h": 2.9, "r": 1.62, "planes": 3},
		{"y": 8.1, "h": 2.4, "r": 1.05, "planes": 2},
	]
	for t: Dictionary in tiers:
		var y_bot: float = float(t["y"])
		var y_top: float = y_bot + float(t["h"])
		var r: float = float(t["r"])
		var planes: int = int(t["planes"])
		for p: int in range(planes):
			var angle: float = (float(p) / float(planes)) * PI
			var dir: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var radial_n: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
			var norm: Vector3 = (radial_n * 0.35 + Vector3.UP * 0.94).normalized()
			var bl: Vector3 = -dir * r + Vector3.UP * y_bot
			var br: Vector3 = dir * r + Vector3.UP * y_bot
			var tr: Vector3 = dir * (r * 0.65) + Vector3.UP * y_top
			var tl: Vector3 = -dir * (r * 0.65) + Vector3.UP * y_top
			st.set_normal(norm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
			st.set_normal(norm); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(br)
			st.set_normal(norm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(tr)
			st.set_normal(norm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
			st.set_normal(norm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(tr)
			st.set_normal(norm); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(tl)

	return st.commit()


func _build_crossed_bush_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: int in range(3):
		var a: float = float(p) * (PI / 3.0)
		var d: Vector3 = Vector3(cos(a), 0.0, sin(a)) * 1.15
		var n: Vector3 = (Vector3(-sin(a), 0.0, cos(a)) * 0.35 + Vector3.UP * 0.94).normalized()
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(-d)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(d)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(d + Vector3.UP * 1.65)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(-d)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(d + Vector3.UP * 1.65)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(-d + Vector3.UP * 1.65)
	return st.commit()


func _build_valley_river_and_backdrop() -> void:
	# Shimmering distant river deep in the mountain gorge on the +X side
	var river: MeshInstance3D = MeshInstance3D.new()
	river.name = "ValleyRiver"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(220.0, 4800.0)
	river.mesh = plane
	river.material_override = mats.valley_water_mat
	river.position = Vector3(88.0, -24.5, RouteData.TOTAL_LENGTH * 0.5)
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)

	# Far valley floor safely below gorge peaks so horizon never leaks void
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	floor_mi.name = "HorizonFloor"
	var fp: PlaneMesh = PlaneMesh.new()
	fp.size = Vector2(2400.0, 5600.0)
	floor_mi.mesh = fp
	floor_mi.material_override = mats.terrain_mat
	floor_mi.position = Vector3(0.0, -28.0, RouteData.TOTAL_LENGTH * 0.5)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	# Solid valley-floor safety collider so nothing can ever fall into infinite void
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "HorizonFloorBody"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	floor_body.position = Vector3(0.0, -29.0, RouteData.TOTAL_LENGTH * 0.5)
	var fcs: CollisionShape3D = CollisionShape3D.new()
	var fbox: BoxShape3D = BoxShape3D.new()
	fbox.size = Vector3(2400.0, 2.0, 5600.0)
	fcs.shape = fbox
	floor_body.add_child(fcs)
	add_child(floor_body)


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

	_build_road_and_mountain_gorge(chunk, s_start, s_end)
	_build_median_and_mountain_bollards(chunk, s_start, s_end, mid_zone)
	_build_electric_poles_and_wires(chunk, s_start, s_end, mid_zone)
	_build_pine_forest_multimesh(chunk, chunk_id, s_start, s_end, mid_zone)

	if chunk_id == 0:
		landmarks.build_bus_terminal(chunk, 36.0, "SHIMLA / JAIPUR ISBT  •  NH-48", 1.0)
	if chunk_id == 29:
		landmarks.build_bus_terminal(chunk, 3450.0, "AJMER GATE BUS STAND", 1.0)

	for i: int in range(route.stops.size()):
		var st: Dictionary = route.stops[i]
		var st_s: float = float(st["s"])
		if st_s >= s_start and st_s < s_end and i > 0 and i < route.stops.size() - 1:
			landmarks.build_bus_stop(chunk, st_s, str(st["name"]))

	if chunk_id == 3:
		landmarks.build_highway_gantry(chunk, 410.0, "GORGE HIGHWAY  →  AJMER 178 KM  •  TOLL 1 KM")
	elif chunk_id == 9:
		landmarks.build_highway_gantry(chunk, 1140.0, "FASTag TOLL PLAZA AHEAD  •  KEEP LEFT")
	elif chunk_id == 14:
		landmarks.build_highway_gantry(chunk, 1720.0, "SHARMA JI DHABA 150M  •  TOWN MARKET 700M")
	elif chunk_id == 20:
		landmarks.build_highway_gantry(chunk, 2440.0, "TOWN MARKET AREA  •  SPEED LIMIT 40 KM/H")

	if s_start <= RouteData.TOLL_CENTER_S and RouteData.TOLL_CENTER_S < s_end:
		landmarks.build_toll_plaza(chunk, RouteData.TOLL_CENTER_S)

	if s_start <= RouteData.DHABA_CENTER_S and RouteData.DHABA_CENTER_S < s_end:
		landmarks.build_dhaba(chunk, RouteData.DHABA_CENTER_S)

	if mid_zone == RouteData.ZoneType.TOWN:
		landmarks.build_shopfront_row(chunk, s_start + 4.0, s_end - 4.0, 1.0, chunk_id * 13)
		landmarks.build_shopfront_row(chunk, s_start + 6.0, s_end - 4.0, -1.0, chunk_id * 19 + 5)

	if chunk_id > 0 and chunk_id % 2 == 0 and mid_zone != RouteData.ZoneType.TOLL:
		var km_rem: int = maxi(1, 180 - chunk_id * 2)
		landmarks.build_km_milestone(chunk, s_start + 60.0, "NH-48\n%d KM" % km_rem)

	for i: int in range(route.speed_breaker_positions.size()):
		var sb_s: float = route.speed_breaker_positions[i]
		if sb_s >= s_start and sb_s < s_end:
			landmarks.build_speed_breaker(chunk, sb_s)

	return chunk


func _landmark_flat_factor(s: float, side: float) -> float:
	# Flatten mountain cliffs/gorge gently where major roadside buildings sit
	var flat: float = 1.0
	if s < 250.0:
		flat = minf(flat, clampf(s / 250.0, 0.14, 1.0))
	if absf(s - RouteData.TOLL_CENTER_S) < 150.0:
		flat = minf(flat, 0.15)
	if side > 0.0 and absf(s - RouteData.DHABA_CENTER_S) < 120.0:
		flat = minf(flat, 0.08)
	if s > 2360.0 and s < 3540.0:
		flat = minf(flat, 0.22)
	return flat


func _mountain_height(s: float, lat_abs: float, side: float, wx: float, wz: float) -> float:
	var flat: float = _landmark_flat_factor(s, side)
	var n_fbm: float = _noise_macro.get_noise_2d(wx, wz) # -1..1
	var n_rdg: float = 1.0 - absf(_noise_ridge.get_noise_2d(wx, wz)) # 0..1 sharp ridges
	var detail: float = n_fbm * 16.0 + n_rdg * 22.0

	if side < 0.0:
		# RIGHT SIDE (-X): Towering Himalayan / Western Ghats rock cliff wall!
		var d: float = maxf(0.0, lat_abs - RouteData.HALF_ROAD - 4.0)
		var cliff_profile: float = pow(clampf(d / 65.0, 0.0, 1.6), 1.05) * 44.0
		var h: float = cliff_profile + (detail * clampf(d / 32.0, 0.08, 1.0))
		return maxf(0.0, h * flat)
	else:
		# LEFT SIDE (+X): Dramatic valley gorge drop plunging to river, then rising opposite mountain range!
		var d: float = maxf(0.0, lat_abs - RouteData.HALF_ROAD - 3.5)
		if d < 52.0:
			var drop_t: float = clampf(d / 42.0, 0.0, 1.0)
			var drop_y: float = -sin(drop_t * PI * 0.5) * 26.0 + n_fbm * 3.5 * drop_t
			return drop_y * flat
		else:
			# Across the gorge: colossal jagged sunset peaks rising up to +80m!
			var far_d: float = d - 52.0
			var ridge_rise: float = pow(clampf(far_d / 75.0, 0.0, 1.6), 1.2) * 58.0 - 24.0
			return (ridge_rise + detail * 1.15) * maxf(0.45, flat)


func _build_road_and_mountain_gorge(chunk: Node3D, s_start: float, s_end: float) -> void:
	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var terr_st: SurfaceTool = SurfaceTool.new()
	terr_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step: float = (s_end - s_start) / float(ROAD_SEGMENTS_PER_CHUNK)
	var half_r: float = RouteData.HALF_ROAD

	# High-subdivision lateral profile offsets from road edge out to 195m peaks!
	var lat_samples: Array[float] = [
		half_r, half_r + 3.5, half_r + 12.0, half_r + 26.0,
		half_r + 44.0, half_r + 68.0, half_r + 102.0, half_r + 144.0, TERRAIN_HALF_WIDTH
	]

	for i: int in range(ROAD_SEGMENTS_PER_CHUNK):
		var s0: float = s_start + float(i) * step
		var s1: float = s0 + step

		var p0: Vector3 = route.get_point(s0)
		var p1: Vector3 = route.get_point(s1)
		var l0: Vector3 = route.get_left(s0)
		var l1: Vector3 = route.get_left(s1)
		var up0: Vector3 = route.get_road_basis(s0).y
		var up1: Vector3 = route.get_road_basis(s1).y

		# Road ribbon
		var r0_r: Vector3 = p0 - l0 * half_r
		var r0_l: Vector3 = p0 + l0 * half_r
		var r1_r: Vector3 = p1 - l1 * half_r
		var r1_l: Vector3 = p1 + l1 * half_r
		_add_quad(road_st, r0_r, r0_l, r1_l, r1_r, up0, up1, Vector2(0.0, s0), Vector2(1.0, s0), Vector2(1.0, s1), Vector2(0.0, s1))

		# Multi-band FastNoiseLite displaced mountain cliffs & gorge
		for side: float in [-1.0, 1.0]:
			for b: int in range(lat_samples.size() - 1):
				var d_in: float = lat_samples[b]
				var d_out: float = lat_samples[b + 1]

				var v0_in_base: Vector3 = p0 + l0 * (d_in * side)
				var v1_in_base: Vector3 = p1 + l1 * (d_in * side)
				var v0_out_base: Vector3 = p0 + l0 * (d_out * side)
				var v1_out_base: Vector3 = p1 + l1 * (d_out * side)

				var y0_in: float = -0.04 if b == 0 else _mountain_height(s0, d_in, side, v0_in_base.x, v0_in_base.z)
				var y1_in: float = -0.04 if b == 0 else _mountain_height(s1, d_in, side, v1_in_base.x, v1_in_base.z)
				var y0_out: float = _mountain_height(s0, d_out, side, v0_out_base.x, v0_out_base.z)
				var y1_out: float = _mountain_height(s1, d_out, side, v1_out_base.x, v1_out_base.z)

				var q0_in: Vector3 = v0_in_base + Vector3.UP * y0_in
				var q1_in: Vector3 = v1_in_base + Vector3.UP * y1_in
				var q0_out: Vector3 = v0_out_base + Vector3.UP * y0_out
				var q1_out: Vector3 = v1_out_base + Vector3.UP * y1_out

				if side > 0.0:
					_add_quad(terr_st, q0_in, q0_out, q1_out, q1_in, Vector3.UP, Vector3.UP, Vector2(d_in * 0.05, s0 * 0.05), Vector2(d_out * 0.05, s0 * 0.05), Vector2(d_out * 0.05, s1 * 0.05), Vector2(d_in * 0.05, s1 * 0.05))
				else:
					_add_quad(terr_st, q0_out, q0_in, q1_in, q1_out, Vector3.UP, Vector3.UP, Vector2(d_out * 0.05, s0 * 0.05), Vector2(d_in * 0.05, s0 * 0.05), Vector2(d_in * 0.05, s1 * 0.05), Vector2(d_out * 0.05, s1 * 0.05))

	road_st.generate_tangents()
	var road_mesh: ArrayMesh = road_st.commit()
	var road_mi: MeshInstance3D = MeshInstance3D.new()
	road_mi.name = "RoadMesh"
	road_mi.mesh = road_mesh
	road_mi.material_override = mats.asphalt_mat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(road_mi)

	var road_body: StaticBody3D = StaticBody3D.new()
	road_body.name = "RoadBody"
	road_body.collision_layer = 1
	road_body.collision_mask = 0
	var road_col: CollisionShape3D = CollisionShape3D.new()
	road_col.shape = road_mesh.create_trimesh_shape()
	road_body.add_child(road_col)
	chunk.add_child(road_body)

	terr_st.generate_normals()
	var terr_mesh: ArrayMesh = terr_st.commit()
	var terr_mi: MeshInstance3D = MeshInstance3D.new()
	terr_mi.name = "MountainTerrainMesh"
	terr_mi.mesh = terr_mesh
	terr_mi.material_override = mats.terrain_mat
	terr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(terr_mi)

	# Solid ConcavePolygonShape3D collision for EVERY mountain cliff, shoulder & gorge slope
	var terr_body: StaticBody3D = StaticBody3D.new()
	terr_body.name = "MountainTerrainBody"
	terr_body.collision_layer = 1
	terr_body.collision_mask = 0
	var terr_col: CollisionShape3D = CollisionShape3D.new()
	terr_col.shape = terr_mesh.create_trimesh_shape()
	terr_body.add_child(terr_col)
	chunk.add_child(terr_body)


func _add_quad(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	na: Vector3, nb: Vector3,
	ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2
) -> void:
	# Godot 4 clockwise front-face winding facing UP (+Y)
	st.set_normal(na); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(na); st.set_uv(ub); st.add_vertex(b)
	st.set_normal(nb); st.set_uv(uc); st.add_vertex(c)

	st.set_normal(na); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(nb); st.set_uv(uc); st.add_vertex(c)
	st.set_normal(nb); st.set_uv(ud); st.add_vertex(d)


func _build_median_and_mountain_bollards(chunk: Node3D, s_start: float, s_end: float, zone: RouteData.ZoneType) -> void:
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

	# Authentic YELLOW & BLACK Indian mountain cliff-edge safety bollards + stone parapet!
	if zone == RouteData.ZoneType.HIGHWAY or zone == RouteData.ZoneType.DHABA:
		var bollard_step: float = 5.0
		var b_count: int = int((s_end - s_start) / bollard_step)
		var mm_b_yel: MultiMesh = MultiMesh.new()
		mm_b_yel.transform_format = MultiMesh.TRANSFORM_3D
		var yb_mesh: BoxMesh = BoxMesh.new()
		yb_mesh.size = Vector3(0.30, 0.56, 0.30)
		mm_b_yel.mesh = yb_mesh
		mm_b_yel.instance_count = b_count

		var mm_b_blk: MultiMesh = MultiMesh.new()
		mm_b_blk.transform_format = MultiMesh.TRANSFORM_3D
		var bb_mesh: BoxMesh = BoxMesh.new()
		bb_mesh.size = Vector3(0.31, 0.34, 0.31)
		mm_b_blk.mesh = bb_mesh
		mm_b_blk.instance_count = b_count

		var skip_dhaba_pullin: bool = (zone == RouteData.ZoneType.DHABA)
		for i: int in range(b_count):
			var bs: float = s_start + (float(i) + 0.5) * bollard_step
			if skip_dhaba_pullin and absf(bs - RouteData.DHABA_CENTER_S) < 38.0:
				# Hide bollards right at Dhaba gravel entrance apron
				mm_b_yel.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
				mm_b_blk.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			else:
				mm_b_yel.set_instance_transform(i, route.get_transform(bs, 9.65, 0.68, false))
				mm_b_blk.set_instance_transform(i, route.get_transform(bs, 9.65, 0.22, false))

		var mmi_by: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_by.multimesh = mm_b_yel
		mmi_by.material_override = mats.curb_yellow_mat
		mmi_by.visibility_range_end = 340.0
		chunk.add_child(mmi_by)

		var mmi_bb: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_bb.multimesh = mm_b_blk
		mmi_bb.material_override = mats.curb_black_mat
		mmi_bb.visibility_range_end = 300.0
		chunk.add_child(mmi_bb)

		# Low stone parapet guardrail along cliff side (+X)
		var mm_para: MultiMesh = MultiMesh.new()
		mm_para.transform_format = MultiMesh.TRANSFORM_3D
		var pm: BoxMesh = BoxMesh.new()
		pm.size = Vector3(0.42, 0.52, 9.85)
		mm_para.mesh = pm
		mm_para.instance_count = count
		for i: int in range(count):
			var ps: float = s_start + (float(i) + 0.5) * step
			if skip_dhaba_pullin and absf(ps - RouteData.DHABA_CENTER_S) < 38.0:
				mm_para.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			else:
				var px_xf: Transform3D = route.get_transform(ps, 10.15, 0.26, true)
				mm_para.set_instance_transform(i, px_xf)
				# Solid mountain retaining wall & bollard safety barrier collider
				var p_body: StaticBody3D = StaticBody3D.new()
				p_body.name = "ParapetWall"
				p_body.collision_layer = 1
				p_body.collision_mask = 0
				p_body.transform = route.get_transform(ps, 9.95, 0.65, true)
				var pcs: CollisionShape3D = CollisionShape3D.new()
				var pshape: BoxShape3D = BoxShape3D.new()
				pshape.size = Vector3(0.65, 1.30, 10.0)
				pcs.shape = pshape
				p_body.add_child(pcs)
				chunk.add_child(p_body)

		var mmi_para: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_para.multimesh = mm_para
		mmi_para.material_override = mats.stone_parapet_mat
		mmi_para.visibility_range_end = 360.0
		chunk.add_child(mmi_para)

	# Metallic W-beam guardrail on cliff-base side (-X)
	if zone == RouteData.ZoneType.HIGHWAY:
		var mm_rail: MultiMesh = MultiMesh.new()
		mm_rail.transform_format = MultiMesh.TRANSFORM_3D
		var rm: BoxMesh = BoxMesh.new()
		rm.size = Vector3(0.14, 0.34, 9.9)
		mm_rail.mesh = rm
		mm_rail.instance_count = count

		var mm_post: MultiMesh = MultiMesh.new()
		mm_post.transform_format = MultiMesh.TRANSFORM_3D
		mm_post.mesh = _post_mesh
		mm_post.instance_count = count

		for i: int in range(count):
			var s_mid: float = s_start + (float(i) + 0.5) * step
			mm_rail.set_instance_transform(i, route.get_transform(s_mid, -9.55, 0.68, true))
			mm_post.set_instance_transform(i, route.get_transform(s_mid, -9.55, 0.48, false))
			# Solid guardrail collision barrier
			var g_body: StaticBody3D = StaticBody3D.new()
			g_body.name = "Guardrail"
			g_body.collision_layer = 1
			g_body.collision_mask = 0
			g_body.transform = route.get_transform(s_mid, -9.60, 0.65, true)
			var gcs: CollisionShape3D = CollisionShape3D.new()
			var gshape: BoxShape3D = BoxShape3D.new()
			gshape.size = Vector3(0.42, 1.25, 10.0)
			gcs.shape = gshape
			g_body.add_child(gcs)
			chunk.add_child(g_body)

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
			var pole_xf: Transform3D = route.get_transform(sp, px, 4.2, false)
			mm_poles.set_instance_transform(idx, pole_xf)
			idx += 1

			# Solid electric pole collider
			var pole_body: StaticBody3D = StaticBody3D.new()
			pole_body.name = "ElectricPole"
			pole_body.collision_layer = 1
			pole_body.collision_mask = 0
			pole_body.transform = pole_xf
			var pcs: CollisionShape3D = CollisionShape3D.new()
			var pshape: CylinderShape3D = CylinderShape3D.new()
			pshape.radius = 0.22
			pshape.height = 8.4
			pcs.shape = pshape
			pole_body.add_child(pcs)
			chunk.add_child(pole_body)

			var arm: MeshInstance3D = MeshInstance3D.new()
			var am: BoxMesh = BoxMesh.new()
			am.size = Vector3(2.8, 0.12, 0.14)
			arm.mesh = am
			arm.material_override = mats.dark_metal_mat
			arm.transform = route.get_transform(sp, px - 1.3 * side, 8.15, false)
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

		if i < count - 1:
			var sp_next: float = sp + pole_step
			var p_a: Vector3 = route.get_point(sp) + route.get_left(sp) * -10.8 + Vector3.UP * 8.15
			var p_b: Vector3 = route.get_point(sp_next) + route.get_left(sp_next) * -10.8 + Vector3.UP * 8.15
			var mid: Vector3 = (p_a + p_b) * 0.5 - Vector3.UP * 0.65
			var dir: Vector3 = p_b - p_a
			var wire: MeshInstance3D = MeshInstance3D.new()
			var wm: CylinderMesh = CylinderMesh.new()
			wm.top_radius = 0.025
			wm.bottom_radius = 0.025
			wm.height = dir.length()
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


func _sample_exact_terrain_y(s: float, lat_abs: float, side: float) -> float:
	# Match exact rendered mesh vertex chords in _build_road_and_mountain_gorge
	var half_r: float = RouteData.HALF_ROAD
	var lat_samples: Array[float] = [
		half_r, half_r + 3.5, half_r + 12.0, half_r + 26.0,
		half_r + 44.0, half_r + 68.0, half_r + 102.0, half_r + 144.0, TERRAIN_HALF_WIDTH
	]
	var clamped_lat: float = clampf(lat_abs, half_r, TERRAIN_HALF_WIDTH)
	var b_idx: int = 0
	for k: int in range(lat_samples.size() - 1):
		if clamped_lat >= lat_samples[k] and clamped_lat <= lat_samples[k + 1]:
			b_idx = k
			break
	var d_in: float = lat_samples[b_idx]
	var d_out: float = lat_samples[b_idx + 1]
	var t_lat: float = clampf((clamped_lat - d_in) / maxf(0.001, d_out - d_in), 0.0, 1.0)

	# Snap along spline segment step so height sits precisely on rendered triangle chord
	var seg_step: float = RouteData.CHUNK_LENGTH / float(ROAD_SEGMENTS_PER_CHUNK)
	var s0: float = floor(s / seg_step) * seg_step
	var s1: float = s0 + seg_step
	var t_s: float = clampf((s - s0) / seg_step, 0.0, 1.0)

	var p0: Vector3 = route.get_point(s0)
	var p1: Vector3 = route.get_point(s1)
	var l0: Vector3 = route.get_left(s0)
	var l1: Vector3 = route.get_left(s1)

	var q0_in_b: Vector3 = p0 + l0 * (d_in * side)
	var q0_out_b: Vector3 = p0 + l0 * (d_out * side)
	var q1_in_b: Vector3 = p1 + l1 * (d_in * side)
	var q1_out_b: Vector3 = p1 + l1 * (d_out * side)

	var h00: float = p0.y + (-0.04 if b_idx == 0 else _mountain_height(s0, d_in, side, q0_in_b.x, q0_in_b.z))
	var h01: float = p0.y + _mountain_height(s0, d_out, side, q0_out_b.x, q0_out_b.z)
	var h10: float = p1.y + (-0.04 if b_idx == 0 else _mountain_height(s1, d_in, side, q1_in_b.x, q1_in_b.z))
	var h11: float = p1.y + _mountain_height(s1, d_out, side, q1_out_b.x, q1_out_b.z)

	var h_low: float = lerpf(h00, h01, t_lat)
	var h_high: float = lerpf(h10, h11, t_lat)
	return lerpf(h_low, h_high, t_s)


func _build_pine_forest_multimesh(chunk: Node3D, chunk_id: int, s_start: float, s_end: float, zone: RouteData.ZoneType) -> void:
	# Multi-layered Himalayan Deodar / Pine mountain forest using sunlit alpha-tested foliage cards!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 88900 + chunk_id * 421

	var tree_count: int = 34
	if zone == RouteData.ZoneType.TOWN:
		tree_count = 14
	elif zone == RouteData.ZoneType.TOLL or zone == RouteData.ZoneType.TERMINAL:
		tree_count = 20

	var mm_trunks: MultiMesh = MultiMesh.new()
	mm_trunks.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunks.mesh = _pine_trunk_mesh
	mm_trunks.instance_count = tree_count

	var mm_foliage: MultiMesh = MultiMesh.new()
	mm_foliage.transform_format = MultiMesh.TRANSFORM_3D
	mm_foliage.mesh = _pine_foliage_mesh
	mm_foliage.instance_count = tree_count

	for i: int in range(tree_count):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var ts: float = rng.randf_range(s_start + 2.0, s_end - 2.0)
		var min_x: float = 13.5
		if zone == RouteData.ZoneType.DHABA and side > 0.0:
			min_x = 34.0
		elif zone == RouteData.ZoneType.TOWN:
			min_x = 28.0
		elif zone == RouteData.ZoneType.TOLL:
			min_x = 18.5
		elif zone == RouteData.ZoneType.TERMINAL and side > 0.0:
			min_x = 26.0
		var lat_abs: float = rng.randf_range(min_x, 86.0)
		var sc: float = rng.randf_range(0.88, 1.80)
		var base_road_xf: Transform3D = route.get_transform(ts, lat_abs * side, 0.0, false)
		var ground_y: float = _sample_exact_terrain_y(ts, lat_abs, side)
		# Sink trunk base cleanly into steep mountain slopes so zero trees ever float!
		var tree_pos: Vector3 = Vector3(base_road_xf.origin.x, ground_y - (1.85 * sc), base_road_xf.origin.z)

		var rot_y: float = rng.randf_range(0.0, TAU)
		var b_tr: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3(sc, sc, sc))
		mm_trunks.set_instance_transform(i, Transform3D(b_tr, tree_pos + Vector3.UP * (4.4 * sc)))
		mm_foliage.set_instance_transform(i, Transform3D(b_tr, tree_pos))

	var mmi_trunks: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_trunks.multimesh = mm_trunks
	mmi_trunks.material_override = mats.bark_mat
	mmi_trunks.visibility_range_end = 460.0
	mmi_trunks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	chunk.add_child(mmi_trunks)

	var mmi_foliage: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_foliage.multimesh = mm_foliage
	mmi_foliage.material_override = mats.pine_card_mat if (chunk_id % 2 == 0) else mats.pine_card_alt_mat
	mmi_foliage.visibility_range_end = 560.0
	mmi_foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	chunk.add_child(mmi_foliage)

	# Alpha-tested shrub/bougainvillea cards hugging exact terrain slope
	var bush_count: int = 26
	var mm_bushes: MultiMesh = MultiMesh.new()
	mm_bushes.transform_format = MultiMesh.TRANSFORM_3D
	mm_bushes.mesh = _bush_mesh
	mm_bushes.instance_count = bush_count
	for i: int in range(bush_count):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var bs: float = rng.randf_range(s_start + 1.0, s_end - 1.0)
		var b_min: float = 11.4 if zone == RouteData.ZoneType.HIGHWAY else 23.0
		var lat_abs: float = rng.randf_range(b_min, 38.0)
		var b_xf: Transform3D = route.get_transform(bs, lat_abs * side, 0.0, false)
		var by: float = _sample_exact_terrain_y(bs, lat_abs, side)
		var bsc: float = rng.randf_range(0.65, 1.45)
		var bb: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(bsc, bsc, bsc))
		mm_bushes.set_instance_transform(i, Transform3D(bb, Vector3(b_xf.origin.x, by - (0.35 * bsc), b_xf.origin.z)))

	var mmi_bushes: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi_bushes.multimesh = mm_bushes
	mmi_bushes.material_override = mats.bougainvillea_mat if (chunk_id % 4 == 1) else mats.pine_card_alt_mat
	mmi_bushes.visibility_range_end = 340.0
	mmi_bushes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mmi_bushes)
