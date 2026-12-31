class_name WorldEnvironmentRig
extends Node3D

# Next-gen golden-hour Himalayan / Western Ghats lighting & atmosphere rig:
# - HDR PhysicalSkyMaterial (with optional PanoramaSkyMaterial HDRI override)
# - Low-angle sunset DirectionalLight3D with warm orange-gold PCF shadows
# - ACES Filmic tonemapping + warm-highlights / cool-shadows LUT color grading
# - SSAO, SSR, Volumetric Fog, atmospheric valley depth haze
# - CameraAttributesPractical far Depth of Field for distant mountain peaks
# - Smooth Low / Medium / High quality scaling

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var env: Environment
var cam_attrs: CameraAttributesPractical
var sky_mat: PhysicalSkyMaterial


func _ready() -> void:
	_build_atmosphere()
	GameState.quality_changed.connect(_apply_quality)
	_apply_quality(GameState.graphics_quality)


func _build_color_grading_lut() -> GradientTexture1D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.55, 0.82, 1.0])
	# Subtle cool slate shadows -> neutral midtones -> warm golden sunset highlights
	grad.colors = PackedColorArray([
		Color(0.02, 0.03, 0.06, 1.0),
		Color(0.24, 0.26, 0.31, 1.0),
		Color(0.54, 0.52, 0.50, 1.0),
		Color(0.86, 0.79, 0.69, 1.0),
		Color(1.00, 0.94, 0.84, 1.0),
	])
	var lut: GradientTexture1D = GradientTexture1D.new()
	lut.width = 256
	lut.gradient = grad
	return lut


func _build_sky() -> Sky:
	var sky: Sky = Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	# Plug-and-play HDRI panorama override if user drops res://assets/textures/sky_hdri.hdr
	var hdri_tex: Texture2D = AssetLoader.load_texture("sky_hdri")
	if hdri_tex == null and ResourceLoader.exists("res://assets/textures/sky_hdri.hdr"):
		var r: Resource = ResourceLoader.load("res://assets/textures/sky_hdri.hdr")
		if r is Texture2D:
			hdri_tex = r as Texture2D

	if hdri_tex != null:
		var pano: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
		pano.panorama = hdri_tex
		pano.energy_multiplier = 1.1
		sky.sky_material = pano
	else:
		sky_mat = PhysicalSkyMaterial.new()
		sky_mat.rayleigh_coefficient = 2.6
		sky_mat.rayleigh_color = Color(0.22, 0.42, 0.82)
		sky_mat.mie_coefficient = 0.012
		sky_mat.mie_eccentricity = 0.82
		sky_mat.mie_color = Color(1.0, 0.62, 0.28)
		sky_mat.turbidity = 14.0
		sky_mat.sun_disk_scale = 2.4
		sky_mat.ground_color = Color(0.18, 0.14, 0.11)
		sky_mat.energy_multiplier = 1.25
		sky_mat.use_debanding = true
		sky.sky_material = sky_mat

	return sky


func _build_atmosphere() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = _build_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.78
	env.ambient_light_energy = 0.88
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# 1. Filmic ACES Tonemapping & Color Grading (warm highlights, cool shadows)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.5

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.14
	env.adjustment_color_correction = _build_color_grading_lut()

	# 2. Subtle Cinematic Bloom/Glow for sunset rim, LEDs & volumetric light cones
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.44
	env.glow_strength = 0.70
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	var use_fplus: bool = (not OS.has_feature("mobile")) and (str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "forward_plus")

	# 3. Screen-Space Ambient Occlusion (Forward+; paired with contact AO quads for Mobile)
	env.ssao_enabled = use_fplus
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.6
	env.ssao_power = 1.45
	env.ssao_detail = 0.75
	env.ssao_horizon = 0.08
	env.ssao_sharpness = 0.92
	env.ssao_light_affect = 0.35

	# 4. Screen-Space Reflections (Forward+; paired with Fresnel damp asphalt shader for Mobile)
	env.ssr_enabled = use_fplus
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.8
	env.ssr_depth_tolerance = 0.25

	# 5. Volumetric Fog (Forward+; paired with additive light-cone meshes) + Sunset Valley Depth Fog
	env.volumetric_fog_enabled = use_fplus
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.95, 0.74, 0.52)
	env.volumetric_fog_emission = Color(0.26, 0.16, 0.10)
	env.volumetric_fog_emission_energy = 0.32
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 220.0
	env.volumetric_fog_detail_spread = 1.8

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.84, 0.62, 0.44)
	env.fog_light_energy = 0.96
	env.fog_sun_scatter = 0.52
	env.fog_depth_begin = 95.0
	env.fog_depth_end = 540.0
	env.fog_depth_curve = 1.32
	env.fog_aerial_perspective = 0.55

	# 6. Depth of Field via CameraAttributesPractical (soft distant mountain peaks)
	cam_attrs = CameraAttributesPractical.new()
	cam_attrs.dof_blur_far_enabled = true
	cam_attrs.dof_blur_far_distance = 140.0
	cam_attrs.dof_blur_far_transition = 95.0
	cam_attrs.dof_blur_amount = 0.075
	cam_attrs.dof_blur_near_enabled = false

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	world_env.camera_attributes = cam_attrs
	add_child(world_env)

	# Low-angle golden-hour sunset DirectionalLight3D with soft PCF shadows
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.light_color = Color(1.0, 0.74, 0.44)
	sun_light.light_energy = 1.85
	sun_light.light_indirect_energy = 1.15
	sun_light.rotation_degrees = Vector3(-13.5, -52.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.035
	sun_light.shadow_normal_bias = 1.25
	sun_light.shadow_opacity = 0.90
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 145.0
	sun_light.directional_shadow_blend_splits = true
	add_child(sun_light)


func _apply_quality(quality: GameState.GraphicsQuality) -> void:
	if env == null or sun_light == null:
		return

	var use_fplus: bool = (not OS.has_feature("mobile")) and (str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "forward_plus")
	var vp: Viewport = get_viewport()
	match quality:
		GameState.GraphicsQuality.LOW:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun_light.directional_shadow_max_distance = 75.0
			env.glow_enabled = false
			env.ssao_enabled = false
			env.ssr_enabled = false
			env.volumetric_fog_enabled = false
			env.fog_depth_begin = 80.0
			env.fog_depth_end = 360.0
			if cam_attrs != null:
				cam_attrs.dof_blur_far_enabled = false
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 0.85
		GameState.GraphicsQuality.MEDIUM:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun_light.directional_shadow_max_distance = 145.0
			env.glow_enabled = true
			env.ssao_enabled = use_fplus
			env.ssr_enabled = use_fplus
			env.volumetric_fog_enabled = use_fplus
			env.fog_depth_begin = 95.0
			env.fog_depth_end = 540.0
			if cam_attrs != null:
				cam_attrs.dof_blur_far_enabled = true
				cam_attrs.dof_blur_amount = 0.065
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.scaling_3d_scale = 1.0
		GameState.GraphicsQuality.HIGH:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun_light.directional_shadow_max_distance = 230.0
			env.glow_enabled = true
			env.ssao_enabled = use_fplus
			env.ssr_enabled = use_fplus
			env.volumetric_fog_enabled = use_fplus
			env.fog_depth_begin = 120.0
			env.fog_depth_end = 660.0
			if cam_attrs != null:
				cam_attrs.dof_blur_far_enabled = true
				cam_attrs.dof_blur_amount = 0.09
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.scaling_3d_scale = 1.0
