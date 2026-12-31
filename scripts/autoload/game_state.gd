extends Node

enum GraphicsQuality { LOW, MEDIUM, HIGH }
enum SteeringMode { WHEEL, TILT, BUTTONS }
enum CameraMode { CHASE, COCKPIT, BUMPER }
enum Gear { DRIVE, NEUTRAL, REVERSE }

signal quality_changed(quality: GraphicsQuality)
signal steering_mode_changed(mode: SteeringMode)
signal camera_mode_changed(mode: CameraMode)
signal horn_triggered(world_position: Vector3)
signal bus_stop_reached(stop_index: int, stop_name: String)
signal route_completed()
signal status_message(text: String, duration: float)
signal crash_impact(intensity: float)

var graphics_quality: GraphicsQuality = GraphicsQuality.MEDIUM
var steering_mode: SteeringMode = SteeringMode.WHEEL
var camera_mode: CameraMode = CameraMode.CHASE
var paused: bool = false

# Live telemetry updated by PlayerBusController
var bus_position: Vector3 = Vector3.ZERO
var bus_forward: Vector3 = Vector3(0.0, 0.0, 1.0)
var bus_speed_kmh: float = 0.0
var bus_rpm: float = 650.0
var bus_throttle: float = 0.0
var bus_brake: float = 0.0
var bus_steering: float = 0.0
var bus_gear: Gear = Gear.DRIVE
var headlight_level: int = 1 # 0=Off, 1=Low, 2=High
var left_indicator: bool = false
var right_indicator: bool = false
var door_open: bool = false
var horn_active: bool = false
var air_pressure: float = 1.0

# Route & stops telemetry
var route_distance: float = 0.0
var total_route_length: float = 3600.0
var next_stop_index: int = 1
var next_stop_name: String = "NH-48 Bypass Stop"
var next_stop_distance: float = 950.0
var at_bus_stop: bool = false
var current_stop_name: String = ""
var stops_completed: int = 0
var route_finished: bool = false

# Traffic positions for mini-map rendering
var traffic_positions: Array[Vector3] = []

# Dynamic HUD touch inputs shared with PlayerBusController
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var touch_handbrake: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_graphics_quality(quality: GraphicsQuality) -> void:
	if graphics_quality == quality:
		return
	graphics_quality = quality
	quality_changed.emit(quality)
	var label: String = "MEDIUM"
	match quality:
		GraphicsQuality.LOW:
			label = "LOW (Battery Saver)"
		GraphicsQuality.MEDIUM:
			label = "MEDIUM (60 FPS)"
		GraphicsQuality.HIGH:
			label = "HIGH (Ultra)"
	emit_status("Graphics: " + label, 2.0)


func cycle_graphics_quality() -> void:
	var next_val: int = (int(graphics_quality) + 1) % 3
	set_graphics_quality(next_val as GraphicsQuality)


func set_steering_mode(mode: SteeringMode) -> void:
	if steering_mode == mode:
		return
	steering_mode = mode
	steering_mode_changed.emit(mode)


func set_camera_mode(mode: CameraMode) -> void:
	camera_mode = mode
	camera_mode_changed.emit(mode)


func emit_status(text: String, duration: float = 2.8) -> void:
	status_message.emit(text, duration)


func notify_horn(pos: Vector3) -> void:
	horn_triggered.emit(pos)


func reset_route_progress() -> void:
	route_distance = 0.0
	next_stop_index = 1
	next_stop_name = "NH-48 Bypass Stop"
	next_stop_distance = 950.0
	at_bus_stop = false
	current_stop_name = ""
	stops_completed = 0
	route_finished = false
	door_open = false
