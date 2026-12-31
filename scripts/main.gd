extends Node3D

# Main scene bootstrap for Bharat Simulator India.
# Wires PBRMaterialLibrary, WorldEnvironmentRig, RouteData, RouteChunkManager,
# PlayerBusController, BusCameraRig, TrafficManager, and MobileHUD.

var mats: PBRMaterialLibrary
var route: RouteData
var env_rig: WorldEnvironmentRig
var chunk_mgr: RouteChunkManager
var player_bus: PlayerBusController
var camera_rig: BusCameraRig
var traffic_mgr: TrafficManager
var hud: MobileHUD


func _ready() -> void:
	if OS.has_feature("mobile") or OS.get_name() == "Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	get_tree().paused = false
	GameState.paused = false
	GameState.touch_throttle = 0.0
	GameState.touch_brake = 0.0
	GameState.touch_steer = 0.0
	GameState.touch_handbrake = false
	GameState.horn_active = false
	AudioManager.set_horn_active(false)

	mats = PBRMaterialLibrary.new()
	route = RouteData.new()

	env_rig = WorldEnvironmentRig.new()
	env_rig.name = "EnvironmentRig"
	add_child(env_rig)

	chunk_mgr = RouteChunkManager.new()
	chunk_mgr.name = "RouteChunkManager"
	add_child(chunk_mgr)
	chunk_mgr.setup(route, mats)

	player_bus = PlayerBusController.new()
	player_bus.name = "PlayerBus"
	add_child(player_bus)
	player_bus.setup(route, mats)

	camera_rig = BusCameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.setup(player_bus, mats)

	traffic_mgr = TrafficManager.new()
	traffic_mgr.name = "TrafficManager"
	add_child(traffic_mgr)
	traffic_mgr.setup(route, mats)

	hud = MobileHUD.new()
	hud.name = "MobileHUD"
	add_child(hud)
	hud.setup(player_bus, camera_rig, route)
