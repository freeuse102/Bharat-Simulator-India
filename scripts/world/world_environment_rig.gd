class_name WorldEnvironmentRig
extends Node3D

# Configures golden-hour Indian atmosphere (ACES Filmic, subtle Glow,
# ProceduralSkyMaterial, depth fog hiding far chunk pop-in) and crisp
# mobile-optimized DirectionalLight3D shadows.

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial


func _ready() -> void:
	_build_atmosphere()
	GameState.quality_changed.connect(_apply_quality)
	_apply_quality(GameState.graphics_quality)


func _build_atmosphere() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.34, 0.62)
	sky_mat.sky_horizon_color = Color(0.92, 0.66, 0.42)
	sky_mat.sky_curve = 0.16
	sky_mat.ground_bottom_color = Color(0.32, 0.24, 0.16)
	sky_mat.ground_horizon_color = Color(0.84, 0.62, 0.40)
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 28.0
	sky_mat.sun_curve = 0.18
	sky_mat.energy_multiplier = 1.05

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# ACES Filmic tonemapping
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 6.0

	# Subtle warm bloom/glow for headlights, LED signs & golden horizon
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.38
	env.glow_strength = 0.62
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Subtle atmospheric color warmth
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08

	# Depth haze smoothly hiding chunk streaming boundary
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.86, 0.69, 0.49)
	env.fog_light_energy = 0.92
	env.fog_sun_scatter = 0.38
	env.fog_depth_begin = 115.0
	env.fog_depth_end = 520.0
	env.fog_depth_curve = 1.35
	env.fog_aerial_perspective = 0.45

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	# Warm late-afternoon golden-hour Indian sun
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.light_color = Color(1.0, 0.86, 0.66)
	sun_light.light_energy = 1.55
	sun_light.light_indirect_energy = 1.0
	sun_light.rotation_degrees = Vector3(-24.0, -38.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.4
	sun_light.shadow_opacity = 0.88
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 135.0
	sun_light.directional_shadow_blend_splits = true
	add_child(sun_light)


func _apply_quality(quality: GameState.GraphicsQuality) -> void:
	if env == null or sun_light == null:
		return

	var vp: Viewport = get_viewport()
	match quality:
		GameState.GraphicsQuality.LOW:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun_light.directional_shadow_max_distance = 65.0
			env.glow_enabled = false
			env.fog_depth_begin = 90.0
			env.fog_depth_end = 360.0
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 0.82
		GameState.GraphicsQuality.MEDIUM:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun_light.directional_shadow_max_distance = 135.0
			env.glow_enabled = true
			env.fog_depth_begin = 115.0
			env.fog_depth_end = 520.0
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.scaling_3d_scale = 1.0
		GameState.GraphicsQuality.HIGH:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun_light.directional_shadow_max_distance = 220.0
			env.glow_enabled = true
			env.fog_depth_begin = 145.0
			env.fog_depth_end = 620.0
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.scaling_3d_scale = 1.0
