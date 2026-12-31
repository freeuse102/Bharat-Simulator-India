class_name BusCameraRig
extends Node3D

# Multi-camera rig for Bharat Simulator India:
# - CHASE: Smooth exterior follow cam with touch-orbit drag & auto recenter
# - COCKPIT: Realistic RHD driver seat camera with dashboard gauges & SubViewport wing mirrors
# - BUMPER: Low road-level speed camera

var target_bus: Node3D
var active_cam: Camera3D
var mirror_vp_left: SubViewport
var mirror_vp_right: SubViewport
var mirror_cam_left: Camera3D
var mirror_cam_right: Camera3D

var _orbit_yaw: float = 0.0
var _orbit_pitch: float = 0.14
var _orbit_idle_timer: float = 0.0
var _dragging: bool = false
var _last_touch_index: int = -1
var _smooth_chase_pos: Vector3 = Vector3.ZERO
var _smooth_look_pos: Vector3 = Vector3.ZERO
var _initialized: bool = false
var _shake_strength: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(bus: Node3D, mats: PBRMaterialLibrary) -> void:
	target_bus = bus
	active_cam = Camera3D.new()
	active_cam.name = "MainCamera"
	active_cam.fov = 62.0
	active_cam.near = 0.15
	active_cam.far = 720.0
	active_cam.current = true
	add_child(active_cam)

	_setup_mirrors(mats)
	GameState.camera_mode_changed.connect(_on_mode_changed)
	GameState.crash_impact.connect(add_shake)
	_on_mode_changed(GameState.camera_mode)


func _setup_mirrors(mats: PBRMaterialLibrary) -> void:
	# Optimized low-cost SubViewports updated ONLY when in Cockpit mode
	mirror_vp_left = SubViewport.new()
	mirror_vp_left.size = Vector2i(256, 160)
	mirror_vp_left.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror_vp_left.msaa_3d = Viewport.MSAA_DISABLED
	add_child(mirror_vp_left)

	mirror_cam_left = Camera3D.new()
	mirror_cam_left.fov = 52.0
	mirror_cam_left.near = 0.3
	mirror_cam_left.far = 220.0
	mirror_vp_left.add_child(mirror_cam_left)

	mirror_vp_right = SubViewport.new()
	mirror_vp_right.size = Vector2i(256, 160)
	mirror_vp_right.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror_vp_right.msaa_3d = Viewport.MSAA_DISABLED
	add_child(mirror_vp_right)

	mirror_cam_right = Camera3D.new()
	mirror_cam_right.fov = 52.0
	mirror_cam_right.near = 0.3
	mirror_cam_right.far = 220.0
	mirror_vp_right.add_child(mirror_cam_right)

	mats.mirror_mat_left.albedo_texture = mirror_vp_left.get_texture()
	mats.mirror_mat_right.albedo_texture = mirror_vp_right.get_texture()


func _on_mode_changed(mode: GameState.CameraMode) -> void:
	var in_cockpit: bool = (mode == GameState.CameraMode.COCKPIT)
	if mirror_vp_left != null:
		mirror_vp_left.render_target_update_mode = SubViewport.UPDATE_ALWAYS if in_cockpit else SubViewport.UPDATE_DISABLED
	if mirror_vp_right != null:
		mirror_vp_right.render_target_update_mode = SubViewport.UPDATE_ALWAYS if in_cockpit else SubViewport.UPDATE_DISABLED
	if active_cam != null:
		match mode:
			GameState.CameraMode.CHASE:
				active_cam.fov = 62.0
			GameState.CameraMode.COCKPIT:
				active_cam.fov = 68.0
			GameState.CameraMode.BUMPER:
				active_cam.fov = 66.0


func cycle_camera() -> void:
	var next_mode: int = (int(GameState.camera_mode) + 1) % 3
	GameState.set_camera_mode(next_mode as GameState.CameraMode)
	var label: String = "Chase Cam"
	if next_mode == GameState.CameraMode.COCKPIT:
		label = "Driver Cockpit Cam"
	elif next_mode == GameState.CameraMode.BUMPER:
		label = "Bumper / Wheel Cam"
	GameState.emit_status(label, 1.8)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.camera_mode != GameState.CameraMode.CHASE:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		# Allow upper-center screen touches to orbit chase cam without conflicting with HUD controls
		if st.pressed and st.position.y < get_viewport().get_visible_rect().size.y * 0.62:
			_dragging = true
			_last_touch_index = st.index
			_orbit_idle_timer = 0.0
		elif not st.pressed and st.index == _last_touch_index:
			_dragging = false
			_last_touch_index = -1
	elif event is InputEventScreenDrag and _dragging:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _last_touch_index:
			_orbit_yaw = clampf(_orbit_yaw - sd.relative.x * 0.0045, -1.65, 1.65)
			_orbit_pitch = clampf(_orbit_pitch + sd.relative.y * 0.0032, 0.02, 0.58)
			_orbit_idle_timer = 0.0


func add_shake(amount: float) -> void:
	_shake_strength = clampf(maxf(_shake_strength, amount), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if target_bus == null or active_cam == null:
		return

	var bus_xf: Transform3D = target_bus.global_transform
	match GameState.camera_mode:
		GameState.CameraMode.CHASE:
			_update_chase(bus_xf, delta)
		GameState.CameraMode.COCKPIT:
			_update_cockpit(bus_xf)
		GameState.CameraMode.BUMPER:
			_update_bumper(bus_xf)

	if _shake_strength > 0.004:
		var amp: float = _shake_strength * _shake_strength * 0.42
		active_cam.global_position += Vector3(
			_shake_rng.randf_range(-amp, amp),
			_shake_rng.randf_range(-amp * 0.7, amp * 0.7),
			_shake_rng.randf_range(-amp * 0.4, amp * 0.4)
		)
		_shake_strength = maxf(0.0, _shake_strength - delta * 2.8)


func _update_chase(bus_xf: Transform3D, delta: float) -> void:
	if not _dragging:
		_orbit_idle_timer += delta
		if _orbit_idle_timer > 2.2:
			_orbit_yaw = lerpf(_orbit_yaw, 0.0, clampf(delta * 2.4, 0.0, 1.0))
			_orbit_pitch = lerpf(_orbit_pitch, 0.14, clampf(delta * 2.4, 0.0, 1.0))

	var dist: float = 12.2
	var fwd: Vector3 = bus_xf.basis.z.normalized()
	var back_dir: Vector3 = (-fwd).rotated(Vector3.UP, _orbit_yaw).normalized()
	var desired_pos: Vector3 = bus_xf.origin + Vector3.UP * (2.6 + sin(_orbit_pitch) * dist * 0.72) + back_dir * (cos(_orbit_pitch) * dist)
	var look_target: Vector3 = bus_xf.origin + fwd * 4.5 + Vector3.UP * 2.05

	if not _initialized:
		_smooth_chase_pos = desired_pos
		_smooth_look_pos = look_target
		_initialized = true
	else:
		_smooth_chase_pos = _smooth_chase_pos.lerp(desired_pos, clampf(delta * 6.5, 0.0, 1.0))
		_smooth_look_pos = _smooth_look_pos.lerp(look_target, clampf(delta * 9.0, 0.0, 1.0))

	active_cam.global_position = _smooth_chase_pos
	active_cam.look_at(_smooth_look_pos, Vector3.UP)


func _update_cockpit(bus_xf: Transform3D) -> void:
	# RHD Indian driver eye point (x = -0.74, y = 2.40, z = 4.38)
	var eye_pos: Vector3 = bus_xf * Vector3(-0.74, 2.38, 4.36)
	var look_pos: Vector3 = bus_xf * Vector3(-0.46, 2.18, 22.0)
	active_cam.global_position = eye_pos
	active_cam.look_at(look_pos, bus_xf.basis.y)

	# Keep SubViewport wing mirror cameras looking backward down the bus flanks
	if mirror_cam_left != null:
		var ml_pos: Vector3 = bus_xf * Vector3(1.56, 2.52, 5.15)
		var ml_look: Vector3 = bus_xf * Vector3(2.35, 1.85, -18.0)
		mirror_cam_left.global_position = ml_pos
		mirror_cam_left.look_at(ml_look, Vector3.UP)
	if mirror_cam_right != null:
		var mr_pos: Vector3 = bus_xf * Vector3(-1.56, 2.52, 5.15)
		var mr_look: Vector3 = bus_xf * Vector3(-2.35, 1.85, -18.0)
		mirror_cam_right.global_position = mr_pos
		mirror_cam_right.look_at(mr_look, Vector3.UP)


func _update_bumper(bus_xf: Transform3D) -> void:
	var pos: Vector3 = bus_xf * Vector3(0.0, 1.02, 5.95)
	var look_pos: Vector3 = bus_xf * Vector3(0.0, 0.96, 32.0)
	active_cam.global_position = pos
	active_cam.look_at(look_pos, Vector3.UP)
