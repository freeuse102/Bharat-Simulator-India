class_name MobileHUD
extends CanvasLayer

# Sleek 1920x1080 16:9 widescreen landscape glassmorphic mobile HUD:
# - Top-Left: Live Mini-Map + Next Bus Stop Progress Card
# - Top-Center: Transient Status Toast
# - Top-Right: Quick Action Glass Pill Bar (CAM / LIGHTS / DOOR / SFX / QUAL / PAUSE)
# - Bottom-Left: Selectable Steering Mode (Wheel / Tilt / Arrows)
# - Bottom-Center: Digital Speedometer, RPM & Air Pressure bars, Gear D/N/R, Indicators, Horn
# - Bottom-Right: Multi-touch Brake & Accelerator Pedals

var bus: PlayerBusController
var camera_rig: BusCameraRig
var route: RouteData

var _wheel_ctrl: SteeringWheelControl
var _arrows_box: HBoxContainer
var _tilt_panel: PanelContainer
var _tilt_label: Label
var _minimap: MiniMapControl
var _stop_label: Label
var _stop_progress: ProgressBar
var _status_label: Label
var _status_timer: float = 0.0

var _speed_lbl: Label
var _rpm_bar: ProgressBar
var _air_bar: ProgressBar
var _gear_btn: Button
var _btn_ind_l: Button
var _btn_ind_r: Button
var _btn_hl: Button
var _btn_door: Button
var _btn_quality: Button
var _btn_mute: Button
var _btn_gas: Button
var _btn_brake: Button
var _btn_horn: Button

var _steer_btn_left: bool = false
var _steer_btn_right: bool = false
var _pause_overlay: Control
var _route_done_overlay: Control
var _steer_mode_btns: Array[Button] = []
var _quality_btns: Array[Button] = []


func setup(player_bus: PlayerBusController, cam_rig: BusCameraRig, route_data: RouteData) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = player_bus
	camera_rig = cam_rig
	route = route_data
	_build_hud()
	_connect_signals()
	_update_steering_mode_ui(GameState.steering_mode)
	_update_quality_ui(GameState.graphics_quality)


func _glass_style(bg: Color = Color(0.05, 0.08, 0.13, 0.62), border: Color = Color(1.0, 1.0, 1.0, 0.18), radius: int = 16) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_hud_btn(text: String, min_sz: Vector2, bg: Color = Color(0.07, 0.10, 0.16, 0.68), font_sz: int = 18) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	b.add_theme_stylebox_override("normal", _glass_style(bg, Color(1.0, 1.0, 1.0, 0.22), 14))
	b.add_theme_stylebox_override("hover", _glass_style(bg.lightened(0.10), Color(1.0, 0.85, 0.45, 0.55), 14))
	b.add_theme_stylebox_override("pressed", _glass_style(Color(0.94, 0.52, 0.08, 0.86), Color(1.0, 0.88, 0.55, 0.95), 14))
	return b


func _build_hud() -> void:
	var root: Control = Control.new()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# === TOP-LEFT: Landscape Mini-Map + Next Stop Card ===
	var tl_box: VBoxContainer = VBoxContainer.new()
	tl_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_box.offset_left = 30
	tl_box.offset_top = 24
	tl_box.add_theme_constant_override("separation", 10)
	root.add_child(tl_box)

	var mm_wrap: PanelContainer = PanelContainer.new()
	mm_wrap.add_theme_stylebox_override("panel", _glass_style(Color(0.04, 0.06, 0.09, 0.58), Color(1.0, 1.0, 1.0, 0.22), 14))
	_minimap = MiniMapControl.new()
	_minimap.setup(route)
	_minimap.custom_minimum_size = Vector2(230.0, 186.0)
	mm_wrap.add_child(_minimap)
	tl_box.add_child(mm_wrap)

	var stop_card: PanelContainer = PanelContainer.new()
	stop_card.custom_minimum_size = Vector2(290, 0)
	stop_card.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.08, 0.14, 0.72), Color(0.96, 0.66, 0.18, 0.42), 12))
	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	_stop_label = Label.new()
	_stop_label.text = "NEXT: NH-48 Bypass • 914 m"
	_stop_label.add_theme_font_size_override("font_size", 17)
	_stop_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	sv.add_child(_stop_label)
	_stop_progress = ProgressBar.new()
	_stop_progress.show_percentage = false
	_stop_progress.custom_minimum_size = Vector2(258, 10)
	_stop_progress.add_theme_stylebox_override("background", _glass_style(Color(0.16, 0.20, 0.26, 0.85), Color.TRANSPARENT, 5))
	_stop_progress.add_theme_stylebox_override("fill", _glass_style(Color(0.96, 0.56, 0.10, 0.96), Color.TRANSPARENT, 5))
	sv.add_child(_stop_progress)
	stop_card.add_child(sv)
	tl_box.add_child(stop_card)

	# === TOP-CENTER: Transient Status Toast ===
	_status_label = Label.new()
	_status_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_status_label.offset_top = 28
	_status_label.offset_bottom = 78
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 24)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	_status_label.add_theme_constant_override("shadow_offset_y", 2)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_status_label)

	# === TOP-RIGHT: Quick Action Glass Pill Bar ===
	var tr_bar: HBoxContainer = HBoxContainer.new()
	tr_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_bar.offset_right = -30
	tr_bar.offset_top = 24
	tr_bar.offset_left = -820
	tr_bar.alignment = BoxContainer.ALIGNMENT_END
	tr_bar.add_theme_constant_override("separation", 12)
	root.add_child(tr_bar)

	var btn_recover: Button = _make_hud_btn("RECOVER", Vector2(118, 64), Color(0.62, 0.34, 0.06, 0.82), 16)
	btn_recover.pressed.connect(func() -> void: bus.recover_to_road())
	tr_bar.add_child(btn_recover)

	var btn_cam: Button = _make_hud_btn("CAM", Vector2(88, 64), Color(0.08, 0.12, 0.18, 0.72), 18)
	btn_cam.pressed.connect(func() -> void: camera_rig.cycle_camera())
	tr_bar.add_child(btn_cam)

	_btn_hl = _make_hud_btn("LIGHTS", Vector2(104, 64), Color(0.08, 0.12, 0.18, 0.72), 17)
	_btn_hl.pressed.connect(func() -> void: bus.cycle_headlights())
	tr_bar.add_child(_btn_hl)

	_btn_door = _make_hud_btn("DOOR", Vector2(92, 64), Color(0.08, 0.12, 0.18, 0.72), 17)
	_btn_door.pressed.connect(func() -> void: bus.toggle_door())
	tr_bar.add_child(_btn_door)

	_btn_mute = _make_hud_btn("SFX", Vector2(78, 64), Color(0.08, 0.12, 0.18, 0.72), 17)
	_btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		_btn_mute.text = "MUTE" if AudioManager.muted else "SFX"
	)
	tr_bar.add_child(_btn_mute)

	_btn_quality = _make_hud_btn("MED", Vector2(82, 64), Color(0.10, 0.14, 0.20, 0.72), 17)
	_btn_quality.pressed.connect(func() -> void: GameState.cycle_graphics_quality())
	tr_bar.add_child(_btn_quality)

	var btn_pause: Button = _make_hud_btn("II", Vector2(72, 64), Color(0.48, 0.16, 0.12, 0.80), 22)
	btn_pause.pressed.connect(_toggle_pause)
	tr_bar.add_child(btn_pause)

	# === BOTTOM-LEFT: Selectable Steering Mode (Wheel / Buttons / Tilt) ===
	var bl_wrap: Control = Control.new()
	bl_wrap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_wrap.offset_left = 36
	bl_wrap.offset_bottom = -28
	bl_wrap.offset_top = -340
	bl_wrap.offset_right = 360
	bl_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bl_wrap)

	_wheel_ctrl = SteeringWheelControl.new()
	_wheel_ctrl.position = Vector2(0, 14)
	_wheel_ctrl.size = Vector2(286, 286)
	_wheel_ctrl.custom_minimum_size = Vector2(286, 286)
	bl_wrap.add_child(_wheel_ctrl)

	_arrows_box = HBoxContainer.new()
	_arrows_box.position = Vector2(0, 168)
	_arrows_box.add_theme_constant_override("separation", 20)
	var b_left: Button = _make_hud_btn("◄", Vector2(140, 128), Color(0.08, 0.11, 0.16, 0.74), 46)
	b_left.button_down.connect(func() -> void: _steer_btn_left = true)
	b_left.button_up.connect(func() -> void: _steer_btn_left = false)
	var b_right: Button = _make_hud_btn("►", Vector2(140, 128), Color(0.08, 0.11, 0.16, 0.74), 46)
	b_right.button_down.connect(func() -> void: _steer_btn_right = true)
	b_right.button_up.connect(func() -> void: _steer_btn_right = false)
	_arrows_box.add_child(b_left)
	_arrows_box.add_child(b_right)
	bl_wrap.add_child(_arrows_box)

	_tilt_panel = PanelContainer.new()
	_tilt_panel.position = Vector2(8, 198)
	_tilt_panel.custom_minimum_size = Vector2(260, 92)
	_tilt_panel.add_theme_stylebox_override("panel", _glass_style(Color(0.06, 0.10, 0.15, 0.74), Color(0.96, 0.66, 0.18, 0.45), 14))
	_tilt_label = Label.new()
	_tilt_label.text = "TILT STEER ACTIVE\n0°"
	_tilt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tilt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tilt_label.add_theme_font_size_override("font_size", 18)
	_tilt_panel.add_child(_tilt_label)
	bl_wrap.add_child(_tilt_panel)

	# === BOTTOM-CENTER: Widescreen Speedometer Cluster ===
	var bc_panel: PanelContainer = PanelContainer.new()
	bc_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bc_panel.offset_left = -255
	bc_panel.offset_right = 255
	bc_panel.offset_bottom = -22
	bc_panel.offset_top = -182
	bc_panel.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.08, 0.12, 0.74), Color(1.0, 1.0, 1.0, 0.22), 20))
	root.add_child(bc_panel)

	var bc_h: HBoxContainer = HBoxContainer.new()
	bc_h.alignment = BoxContainer.ALIGNMENT_CENTER
	bc_h.add_theme_constant_override("separation", 16)
	bc_panel.add_child(bc_h)

	_btn_ind_l = _make_hud_btn("◄ IND", Vector2(92, 92), Color(0.09, 0.12, 0.18, 0.76), 16)
	_btn_ind_l.pressed.connect(func() -> void: bus.toggle_left_indicator())
	bc_h.add_child(_btn_ind_l)

	var dash_v: VBoxContainer = VBoxContainer.new()
	dash_v.alignment = BoxContainer.ALIGNMENT_CENTER
	dash_v.add_theme_constant_override("separation", 4)
	_speed_lbl = Label.new()
	_speed_lbl.text = "00"
	_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_lbl.add_theme_font_size_override("font_size", 52)
	_speed_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	dash_v.add_child(_speed_lbl)
	var unit_lbl: Label = Label.new()
	unit_lbl.text = "KM/H"
	unit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unit_lbl.add_theme_font_size_override("font_size", 14)
	unit_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.86))
	dash_v.add_child(unit_lbl)

	_rpm_bar = ProgressBar.new()
	_rpm_bar.show_percentage = false
	_rpm_bar.custom_minimum_size = Vector2(156, 9)
	_rpm_bar.add_theme_stylebox_override("background", _glass_style(Color(0.18, 0.22, 0.28, 0.9), Color.TRANSPARENT, 4))
	_rpm_bar.add_theme_stylebox_override("fill", _glass_style(Color(0.24, 0.86, 0.46, 0.95), Color.TRANSPARENT, 4))
	dash_v.add_child(_rpm_bar)

	_air_bar = ProgressBar.new()
	_air_bar.show_percentage = false
	_air_bar.custom_minimum_size = Vector2(156, 6)
	_air_bar.add_theme_stylebox_override("background", _glass_style(Color(0.18, 0.20, 0.24, 0.9), Color.TRANSPARENT, 3))
	_air_bar.add_theme_stylebox_override("fill", _glass_style(Color(0.32, 0.72, 0.98, 0.95), Color.TRANSPARENT, 3))
	dash_v.add_child(_air_bar)
	bc_h.add_child(dash_v)

	_gear_btn = _make_hud_btn("D", Vector2(72, 92), Color(0.12, 0.36, 0.20, 0.86), 30)
	_gear_btn.pressed.connect(func() -> void: bus.cycle_gear())
	bc_h.add_child(_gear_btn)

	_btn_ind_r = _make_hud_btn("IND ►", Vector2(92, 92), Color(0.09, 0.12, 0.18, 0.76), 16)
	_btn_ind_r.pressed.connect(func() -> void: bus.toggle_right_indicator())
	bc_h.add_child(_btn_ind_r)

	# Horn button centered directly above the speedometer cluster
	_btn_horn = _make_hud_btn("HORN", Vector2(152, 62), Color(0.88, 0.48, 0.06, 0.90), 21)
	_btn_horn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_btn_horn.offset_left = -76
	_btn_horn.offset_right = 76
	_btn_horn.offset_bottom = -194
	_btn_horn.offset_top = -256
	_btn_horn.button_down.connect(func() -> void: GameState.horn_active = true)
	_btn_horn.button_up.connect(func() -> void: GameState.horn_active = false)
	root.add_child(_btn_horn)

	# === BOTTOM-RIGHT: Responsive Brake & Accelerator Pedals ===
	var br_box: HBoxContainer = HBoxContainer.new()
	br_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_box.offset_right = -36
	br_box.offset_bottom = -28
	br_box.offset_left = -350
	br_box.offset_top = -286
	br_box.alignment = BoxContainer.ALIGNMENT_END
	br_box.add_theme_constant_override("separation", 22)
	root.add_child(br_box)

	_btn_brake = _make_hud_btn("BRAKE", Vector2(130, 178), Color(0.58, 0.12, 0.10, 0.82), 20)
	_btn_brake.button_down.connect(func() -> void: GameState.touch_brake = 1.0)
	_btn_brake.button_up.connect(func() -> void: GameState.touch_brake = 0.0)
	br_box.add_child(_btn_brake)

	_btn_gas = _make_hud_btn("ACCEL", Vector2(138, 250), Color(0.10, 0.46, 0.24, 0.84), 22)
	_btn_gas.button_down.connect(func() -> void: GameState.touch_throttle = 1.0)
	_btn_gas.button_up.connect(func() -> void: GameState.touch_throttle = 0.0)
	br_box.add_child(_btn_gas)

	_build_pause_overlay(root)
	_build_route_complete_overlay(root)


func _build_pause_overlay(parent: Control) -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.02, 0.04, 0.07, 0.72)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	parent.add_child(_pause_overlay)

	var card: PanelContainer = PanelContainer.new()
	card.process_mode = Node.PROCESS_MODE_ALWAYS
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -330
	card.offset_right = 330
	card.offset_top = -275
	card.offset_bottom = 275
	card.add_theme_stylebox_override("panel", _glass_style(Color(0.07, 0.10, 0.15, 0.96), Color(0.96, 0.62, 0.16, 0.68), 22))
	_pause_overlay.add_child(card)

	var v: VBoxContainer = VBoxContainer.new()
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)

	var title: Label = Label.new()
	title.text = "BHARAT SIMULATOR INDIA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44))
	v.add_child(title)

	var sub_steer: Label = Label.new()
	sub_steer.text = "Steering Mode"
	sub_steer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_steer.add_theme_font_size_override("font_size", 18)
	v.add_child(sub_steer)

	var sm_row: HBoxContainer = HBoxContainer.new()
	sm_row.process_mode = Node.PROCESS_MODE_ALWAYS
	sm_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sm_row.add_theme_constant_override("separation", 14)
	var sm_names: Array[String] = ["WHEEL", "TILT", "ARROWS"]
	for i: int in range(3):
		var sb: Button = _make_hud_btn(sm_names[i], Vector2(162, 58), Color(0.12, 0.16, 0.22, 0.94), 18)
		var mode_idx: int = i
		sb.pressed.connect(func() -> void: GameState.set_steering_mode(mode_idx as GameState.SteeringMode))
		sm_row.add_child(sb)
		_steer_mode_btns.append(sb)
	v.add_child(sm_row)

	var sub_q: Label = Label.new()
	sub_q.text = "Graphics Quality (60 FPS Landscape)"
	sub_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_q.add_theme_font_size_override("font_size", 18)
	v.add_child(sub_q)

	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.process_mode = Node.PROCESS_MODE_ALWAYS
	q_row.alignment = BoxContainer.ALIGNMENT_CENTER
	q_row.add_theme_constant_override("separation", 14)
	var q_names: Array[String] = ["LOW", "MEDIUM", "HIGH"]
	for i: int in range(3):
		var qb: Button = _make_hud_btn(q_names[i], Vector2(162, 58), Color(0.12, 0.16, 0.22, 0.94), 18)
		var q_idx: int = i
		qb.pressed.connect(func() -> void: GameState.set_graphics_quality(q_idx as GameState.GraphicsQuality))
		q_row.add_child(qb)
		_quality_btns.append(qb)
	v.add_child(q_row)

	var btn_recover_menu: Button = _make_hud_btn("RECOVER BUS TO ROAD", Vector2(514, 56), Color(0.68, 0.38, 0.06, 0.94), 19)
	btn_recover_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_recover_menu.pressed.connect(func() -> void:
		bus.recover_to_road()
		_set_paused(false)
	)
	v.add_child(btn_recover_menu)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.process_mode = Node.PROCESS_MODE_ALWAYS
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 18)
	var btn_resume: Button = _make_hud_btn("RESUME DRIVE", Vector2(248, 66), Color(0.10, 0.50, 0.24, 0.96), 20)
	btn_resume.pressed.connect(func() -> void: _set_paused(false))
	var btn_reset: Button = _make_hud_btn("RESTART ROUTE", Vector2(248, 66), Color(0.62, 0.18, 0.12, 0.96), 20)
	btn_reset.pressed.connect(func() -> void:
		_set_paused(false)
		GameState.touch_throttle = 0.0
		GameState.touch_brake = 0.0
		GameState.touch_steer = 0.0
		GameState.horn_active = false
		AudioManager.set_horn_active(false)
		GameState.reset_route_progress()
		get_tree().reload_current_scene()
	)
	act_row.add_child(btn_resume)
	act_row.add_child(btn_reset)
	v.add_child(act_row)


func _build_route_complete_overlay(parent: Control) -> void:
	_route_done_overlay = ColorRect.new()
	_route_done_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_route_done_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_route_done_overlay.color = Color(0.02, 0.05, 0.04, 0.72)
	_route_done_overlay.visible = false
	parent.add_child(_route_done_overlay)

	var card: PanelContainer = PanelContainer.new()
	card.process_mode = Node.PROCESS_MODE_ALWAYS
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -290
	card.offset_right = 290
	card.offset_top = -170
	card.offset_bottom = 170
	card.add_theme_stylebox_override("panel", _glass_style(Color(0.06, 0.12, 0.10, 0.95), Color(0.24, 0.90, 0.48, 0.72), 22))
	_route_done_overlay.add_child(card)

	var v: VBoxContainer = VBoxContainer.new()
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	card.add_child(v)

	var lbl: Label = Label.new()
	lbl.text = "ROUTE COMPLETED!\nWelcome to Ajmer Gate Bus Stand"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(0.88, 1.0, 0.90))
	v.add_child(lbl)

	var btn_again: Button = _make_hud_btn("DRIVE AGAIN", Vector2(260, 68), Color(0.10, 0.52, 0.28, 0.95), 22)
	btn_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_again.pressed.connect(func() -> void:
		_route_done_overlay.visible = false
		get_tree().paused = false
		GameState.paused = false
		GameState.reset_route_progress()
		get_tree().reload_current_scene()
	)
	v.add_child(btn_again)


func _connect_signals() -> void:
	GameState.status_message.connect(_on_status_message)
	GameState.steering_mode_changed.connect(_update_steering_mode_ui)
	GameState.quality_changed.connect(_update_quality_ui)
	GameState.route_completed.connect(func() -> void: _route_done_overlay.visible = true)


func _on_status_message(text: String, duration: float) -> void:
	_status_label.text = text
	_status_timer = duration


func _update_steering_mode_ui(mode: GameState.SteeringMode) -> void:
	_wheel_ctrl.visible = (mode == GameState.SteeringMode.WHEEL)
	_tilt_panel.visible = (mode == GameState.SteeringMode.TILT)
	_arrows_box.visible = (mode == GameState.SteeringMode.BUTTONS)
	for i: int in range(_steer_mode_btns.size()):
		var active: bool = (i == int(mode))
		var bg: Color = Color(0.76, 0.42, 0.06, 0.96) if active else Color(0.12, 0.16, 0.22, 0.94)
		var brd: Color = Color(1.0, 0.88, 0.42, 0.95) if active else Color(1.0, 1.0, 1.0, 0.22)
		_steer_mode_btns[i].add_theme_stylebox_override("normal", _glass_style(bg, brd, 14))
		_steer_mode_btns[i].modulate = Color.WHITE


func _update_quality_ui(q: GameState.GraphicsQuality) -> void:
	var labels: Array[String] = ["LOW", "MED", "HIGH"]
	_btn_quality.text = labels[int(q)]
	for i: int in range(_quality_btns.size()):
		var active: bool = (i == int(q))
		var bg: Color = Color(0.76, 0.42, 0.06, 0.96) if active else Color(0.12, 0.16, 0.22, 0.94)
		var brd: Color = Color(1.0, 0.88, 0.42, 0.95) if active else Color(1.0, 1.0, 1.0, 0.22)
		_quality_btns[i].add_theme_stylebox_override("normal", _glass_style(bg, brd, 14))
		_quality_btns[i].modulate = Color.WHITE


func _set_paused(should_pause: bool) -> void:
	GameState.paused = should_pause
	get_tree().paused = should_pause
	_pause_overlay.visible = should_pause
	if should_pause:
		GameState.touch_throttle = 0.0
		GameState.touch_brake = 0.0
		GameState.horn_active = false
		AudioManager.set_horn_active(false)


func _toggle_pause() -> void:
	_set_paused(not GameState.paused)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
	elif event.is_action_pressed("camera_switch"):
		camera_rig.cycle_camera()


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0:
			_status_label.text = ""

	match GameState.steering_mode:
		GameState.SteeringMode.WHEEL:
			GameState.touch_steer = _wheel_ctrl.steer_value
		GameState.SteeringMode.BUTTONS:
			var target: float = (1.0 if _steer_btn_left else 0.0) - (1.0 if _steer_btn_right else 0.0)
			GameState.touch_steer = lerpf(GameState.touch_steer, target, clampf(delta * 8.0, 0.0, 1.0))
		GameState.SteeringMode.TILT:
			var acc: Vector3 = Input.get_accelerometer()
			var tilt_val: float = clampf(-acc.x / 4.2, -1.0, 1.0)
			GameState.touch_steer = lerpf(GameState.touch_steer, tilt_val, clampf(delta * 6.5, 0.0, 1.0))
			_tilt_label.text = "TILT STEER ACTIVE\n%d°" % int(round(rad_to_deg(tilt_val * 0.56)))

	_speed_lbl.text = "%02d" % int(round(absf(GameState.bus_speed_kmh)))
	_rpm_bar.value = clampf(((GameState.bus_rpm - 600.0) / 1900.0) * 100.0, 0.0, 100.0)
	_air_bar.value = clampf(GameState.air_pressure * 100.0, 0.0, 100.0)

	match GameState.bus_gear:
		GameState.Gear.DRIVE: _gear_btn.text = "D"
		GameState.Gear.NEUTRAL: _gear_btn.text = "N"
		GameState.Gear.REVERSE: _gear_btn.text = "R"

	var blink_on: bool = (int(Time.get_ticks_msec() / 420) % 2) == 0
	_btn_ind_l.modulate = Color(1.0, 0.72, 0.16) if (GameState.left_indicator and blink_on) else Color.WHITE
	_btn_ind_r.modulate = Color(1.0, 0.72, 0.16) if (GameState.right_indicator and blink_on) else Color.WHITE
	_btn_hl.modulate = Color(0.75, 0.92, 1.0) if GameState.headlight_level > 0 else Color(0.72, 0.74, 0.78)
	_btn_door.modulate = Color(0.32, 0.96, 0.56) if GameState.door_open else Color.WHITE

	_stop_label.text = "%s • %d m" % [GameState.next_stop_name, int(round(GameState.next_stop_distance))]
	_stop_progress.value = clampf((GameState.route_distance / maxf(1.0, GameState.total_route_length)) * 100.0, 0.0, 100.0)
	if GameState.at_bus_stop and not GameState.door_open:
		_stop_label.text = "AT STOP: Open DOOR to board!"
