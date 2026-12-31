class_name PBRMaterialLibrary
extends RefCounted

# Photorealistic procedural PBR material & shader library for Bharat Simulator India.
# Compact VRAM textures (256px) + custom spatial shaders:
# - Damp highway asphalt with FastNoiseLite Roughness/Normal maps & Fresnel puddles
# - Triplanar Himalayan/Western Ghats cliff rock strata & scree/moss terrain
# - Clear-coat metallic-flake vehicle paint with lower-chassis road grime
# - Volumetric headlight beam cones (additive Fresnel + longitudinal fade)
# - Soft radial Contact AO shadow material (prevents floating look on all GPUs)
# - Alpha-tested Himalayan Deodar / Pine needle foliage cards

var asphalt_mat: ShaderMaterial
var terrain_mat: ShaderMaterial
var valley_water_mat: ShaderMaterial
var glass_dark_mat: ShaderMaterial
var glass_windshield_mat: ShaderMaterial
var volumetric_beam_mat: ShaderMaterial
var volumetric_beam_amber_mat: ShaderMaterial
var contact_ao_mat: StandardMaterial3D
var mirror_mat_left: StandardMaterial3D
var mirror_mat_right: StandardMaterial3D
var dust_particle_mat: StandardMaterial3D

var concrete_mat: StandardMaterial3D
var concrete_dark_mat: StandardMaterial3D
var stone_parapet_mat: StandardMaterial3D
var gravel_apron_mat: StandardMaterial3D
var curb_yellow_mat: StandardMaterial3D
var curb_black_mat: StandardMaterial3D
var barrier_red_mat: StandardMaterial3D
var barrier_white_mat: StandardMaterial3D
var guardrail_steel_mat: StandardMaterial3D
var chrome_mat: StandardMaterial3D
var dark_metal_mat: StandardMaterial3D
var rust_metal_mat: StandardMaterial3D
var rubber_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D
var charpai_mat: StandardMaterial3D
var bark_mat: StandardMaterial3D
var pine_card_mat: StandardMaterial3D
var pine_card_alt_mat: StandardMaterial3D
var bush_mat: StandardMaterial3D
var bougainvillea_mat: StandardMaterial3D
var highway_green_sign_mat: StandardMaterial3D
var toll_blue_mat: StandardMaterial3D
var milestone_yellow_mat: StandardMaterial3D
var milestone_green_mat: StandardMaterial3D
var speed_breaker_yellow_mat: StandardMaterial3D
var warm_bulb_mat: StandardMaterial3D
var street_lamp_mat: StandardMaterial3D

var shop_wall_mats: Array[StandardMaterial3D] = []
var awning_mats: Array[StandardMaterial3D] = []
var _noise_tex_cache: Dictionary = {}


func _init() -> void:
	_build_shaders()
	_build_standard_materials()


func _make_noise_texture(
	seed_val: int,
	freq: float,
	as_normal: bool = false,
	color_a: Color = Color(0.2, 0.2, 0.2),
	color_b: Color = Color(0.8, 0.8, 0.8),
	bump_strength: float = 4.0,
	size: int = 256
) -> NoiseTexture2D:
	var key: String = "%d_%.3f_%s_%s_%s_%d" % [seed_val, freq, str(as_normal), color_a.to_html(), color_b.to_html(), size]
	if _noise_tex_cache.has(key):
		return _noise_tex_cache[key] as NoiseTexture2D

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4
	noise.frequency = freq

	var tex: NoiseTexture2D = NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	if as_normal:
		tex.as_normal_map = true
		tex.bump_strength = bump_strength
	else:
		var grad: Gradient = Gradient.new()
		grad.colors = PackedColorArray([color_a, color_b])
		grad.offsets = PackedFloat32Array([0.0, 1.0])
		tex.color_ramp = grad

	_noise_tex_cache[key] = tex
	return tex


func _build_pine_branch_texture(hue_shift: float) -> ImageTexture:
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 48151 + int(hue_shift * 100.0)

	# Central woody twig stem
	for y: int in range(8, sz - 4):
		var sx: int = sz / 2 + int(sin(float(y) * 0.08) * 3.0)
		for dx: int in range(-2, 3):
			var px: int = clampi(sx + dx, 0, sz - 1)
			img.set_pixel(px, y, Color(0.29, 0.20, 0.12, 1.0))

	# Lush Himalayan pine / deodar needle clusters (#1b3b1e to #2d5a27 + sunlit tips)
	var base_dark: Color = Color(0.11 + hue_shift * 0.04, 0.23 + hue_shift * 0.05, 0.12, 1.0)
	var base_tip: Color = Color(0.22 + hue_shift * 0.06, 0.42 + hue_shift * 0.06, 0.18, 1.0)
	for b: int in range(68):
		var fy: float = rng.randf_range(12.0, float(sz - 10))
		var width_env: float = clampf((fy / float(sz)) * 1.15, 0.18, 0.96)
		var side: float = -1.0 if (b % 2 == 0) else 1.0
		var branch_len: float = width_env * rng.randf_range(34.0, 56.0)
		var angle: float = (-0.52 if side > 0.0 else PI + 0.52) + rng.randf_range(-0.32, 0.25)
		for step_i: int in range(int(branch_len)):
			var t: float = float(step_i) / maxf(1.0, branch_len)
			var cx: float = float(sz) * 0.5 + cos(angle) * float(step_i)
			var cy: float = fy + sin(angle) * float(step_i) * 0.65 + t * t * 10.0
			var col: Color = base_dark.lerp(base_tip, t * 0.8 + rng.randf_range(-0.1, 0.15))
			# Paint needle bristles along branch
			for n: int in range(-4, 5):
				var nx: int = int(cx + rng.randf_range(-2.2, 2.2))
				var ny: int = int(cy + float(n) * 1.45)
				if nx >= 1 and nx < sz - 1 and ny >= 1 and ny < sz - 1:
					img.set_pixel(nx, ny, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_contact_ao_texture() -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.48, 0.80, 1.0])
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.72),
		Color(0.0, 0.0, 0.0, 0.46),
		Color(0.0, 0.0, 0.0, 0.14),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = grad
	return gt


func _build_shaders() -> void:
	# 1. Upgraded Damp Highway Asphalt Shader with FastNoiseLite Roughness/Normal maps
	#    & Fresnel sunset puddle reflections (looks stunning on BOTH Forward+ and Mobile!)
	var asphalt_rough_tex: NoiseTexture2D = _make_noise_texture(
		11, 0.035, false, Color(0.28, 0.28, 0.28), Color(0.92, 0.92, 0.92), 1.0, 256
	)
	var asphalt_norm_tex: NoiseTexture2D = _make_noise_texture(
		19, 0.095, true, Color.BLACK, Color.WHITE, 4.8, 256
	)
	var puddle_mask_tex: NoiseTexture2D = _make_noise_texture(
		37, 0.022, false, Color(0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0), 1.0, 256
	)

	var asphalt_shader: Shader = Shader.new()
	asphalt_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_asphalt : source_color = vec3(0.095, 0.094, 0.098);
uniform vec3 worn_asphalt : source_color = vec3(0.165, 0.158, 0.152);
uniform vec3 dust_color : source_color = vec3(0.42, 0.34, 0.25);
uniform vec3 white_paint : source_color = vec3(0.90, 0.89, 0.85);
uniform vec3 yellow_paint : source_color = vec3(0.92, 0.68, 0.10);
uniform vec3 sunset_reflect : source_color = vec3(1.0, 0.68, 0.38);
uniform float road_width = 18.0;
uniform float dash_cycle = 8.0;
uniform float shoulder_width = 1.75;
uniform bool has_center_median_paint = true;

uniform sampler2D rough_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_noise : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D puddle_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D custom_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_custom_albedo = false;

void fragment() {
	float x_m = (UV.x - 0.5) * road_width;
	float y_m = UV.y;

	vec2 uv_macro = vec2(x_m * 0.06, y_m * 0.045);
	vec2 uv_micro = vec2(x_m * 0.55, y_m * 0.55);

	float r_sample = texture(rough_noise, uv_macro).r;
	float p_sample = texture(puddle_noise, vec2(x_m * 0.055, y_m * 0.025)).r;
	float fine_r = texture(rough_noise, uv_micro).r;

	// Damp reflective puddle mask (strongest along outer wear bands and subtle depressions)
	float puddle = smoothstep(0.62, 0.80, p_sample) * smoothstep(0.2, 1.5, (road_width * 0.5) - abs(x_m));
	float damp_sheen = smoothstep(0.45, 0.72, p_sample) * 0.55;

	vec3 col = mix(base_asphalt, worn_asphalt, r_sample * 0.75 + fine_r * 0.25);
	if (use_custom_albedo) {
		col = mix(col, texture(custom_albedo, vec2(x_m * 0.35, y_m * 0.35)).rgb, 0.65);
	}

	// Darkened rubber tire tracks in each lane
	float d_l1 = abs(abs(x_m) - 2.95);
	float d_l2 = abs(abs(x_m) - 6.20);
	float track = exp(-d_l1 * d_l1 * 3.6) + exp(-d_l2 * d_l2 * 3.6);
	col *= (1.0 - track * 0.22);

	// Wet patches darken asphalt authentically
	col *= (1.0 - damp_sheen * 0.24 - puddle * 0.26);

	// Dusty Indian mountain shoulder gravel buildup
	float edge_dist = (road_width * 0.5) - abs(x_m);
	float dust_mask = smoothstep(shoulder_width + 1.1, 0.0, edge_dist);
	col = mix(col, dust_color, dust_mask * (0.38 + 0.42 * fine_r) * (1.0 - puddle * 0.5));

	// Road markings
	float wear = smoothstep(0.18, 0.85, r_sample * 0.65 + fine_r * 0.35);
	float paint_alpha = 0.0;
	vec3 paint_col = white_paint;

	float outer_line = smoothstep(0.105, 0.04, abs(abs(x_m) - 7.9));
	if (outer_line > 0.01) {
		paint_alpha = max(paint_alpha, outer_line * (0.82 + 0.14 * wear));
		paint_col = white_paint;
	}
	float lane_line = smoothstep(0.095, 0.035, abs(abs(x_m) - 4.65));
	float dash = step(fract(y_m / dash_cycle), 0.44);
	if (lane_line * dash > 0.01) {
		paint_alpha = max(paint_alpha, lane_line * dash * (0.80 + 0.15 * wear));
		paint_col = white_paint;
	}
	if (has_center_median_paint) {
		float med_line = smoothstep(0.10, 0.04, abs(abs(x_m) - 1.15));
		if (med_line > 0.01) {
			paint_alpha = max(paint_alpha, med_line * (0.84 + 0.14 * wear));
			paint_col = yellow_paint;
		}
	}
	col = mix(col, paint_col, clamp(paint_alpha, 0.0, 0.94));

	// Subtle Fresnel sky/sunset reflection on damp asphalt puddles
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);
	float wet_refl = (puddle * 0.68 + damp_sheen * 0.18) * (0.25 + fresnel * 0.85);
	col = mix(col, sunset_reflect * 0.85, clamp(wet_refl * 0.38, 0.0, 0.42));

	ALBEDO = col;
	float base_rough = mix(0.84, 0.56, r_sample * 0.5 + track * 0.42);
	float wet_rough = mix(base_rough, 0.07, clamp(puddle * 0.92 + damp_sheen * 0.38, 0.0, 0.96));
	ROUGHNESS = clamp(wet_rough + dust_mask * 0.20, 0.05, 0.96);
	SPECULAR = mix(0.45, 0.95, puddle);
	METALLIC = mix(0.02, 0.28, puddle);
	CLEARCOAT = puddle * 0.85;
	CLEARCOAT_ROUGHNESS = 0.06;

	vec3 n_micro = texture(normal_noise, uv_micro).rgb;
	NORMAL_MAP = mix(n_micro, vec3(0.5, 0.5, 1.0), puddle * 0.86);
	NORMAL_MAP_DEPTH = mix(0.82, 0.08, puddle);
}
"""
	asphalt_mat = ShaderMaterial.new()
	asphalt_mat.shader = asphalt_shader
	asphalt_mat.set_shader_parameter("rough_noise", asphalt_rough_tex)
	asphalt_mat.set_shader_parameter("normal_noise", asphalt_norm_tex)
	asphalt_mat.set_shader_parameter("puddle_noise", puddle_mask_tex)
	var custom_asphalt: Texture2D = AssetLoader.load_texture("asphalt_albedo")
	if custom_asphalt != null:
		asphalt_mat.set_shader_parameter("custom_albedo", custom_asphalt)
		asphalt_mat.set_shader_parameter("use_custom_albedo", true)

	# 2. Dramatic Himalayan / Western Ghats Mountain Cliff Triplanar Shader
	var cliff_norm_tex: NoiseTexture2D = _make_noise_texture(
		67, 0.075, true, Color.BLACK, Color.WHITE, 5.5, 256
	)
	var terrain_shader: Shader = Shader.new()
	terrain_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 rock_slate : source_color = vec3(0.24, 0.22, 0.21);
uniform vec3 rock_ochre : source_color = vec3(0.42, 0.31, 0.22);
uniform vec3 alpine_moss : source_color = vec3(0.18, 0.26, 0.13);
uniform vec3 dry_grass : source_color = vec3(0.32, 0.31, 0.17);
uniform vec3 gravel_scree : source_color = vec3(0.46, 0.39, 0.31);
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D custom_mud : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_custom_mud = false;

varying vec3 wpos;
varying vec3 wnorm;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float tri_noise(vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z + 0.0001);
	return vnoise(p.yz * scale) * w.x + vnoise(p.xz * scale) * w.y + vnoise(p.xy * scale) * w.z;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n_macro = tri_noise(wpos, wnorm, 0.032);
	float n_mid = tri_noise(wpos, wnorm, 0.14);
	float n_fine = tri_noise(wpos, wnorm, 0.95);

	// Horizontal Himalayan sedimentary cliff striations
	float strata_wave = sin(wpos.y * 0.85 + n_macro * 4.5 + wpos.z * 0.04) * 0.5 + 0.5;
	float strata_fine = sin(wpos.y * 3.1 + n_mid * 3.2) * 0.5 + 0.5;
	vec3 rock_col = mix(rock_slate, rock_ochre, strata_wave * 0.62 + strata_fine * 0.28);
	rock_col *= (0.78 + n_fine * 0.34);

	// Flat/gentle slopes get scree gravel, alpine moss & dry grass
	float slope = clamp(1.0 - abs(wnorm.y), 0.0, 1.0);
	float veg_mask = smoothstep(0.55, 0.16, slope) * smoothstep(0.28, 0.72, n_mid * 0.7 + n_macro * 0.3);
	vec3 ground_col = mix(gravel_scree, dry_grass, smoothstep(0.35, 0.72, n_macro));
	ground_col = mix(ground_col, alpine_moss, smoothstep(0.45, 0.82, n_mid) * 0.72);

	vec3 col = mix(ground_col, rock_col, smoothstep(0.18, 0.44, slope));

	// Higher cliff peaks show cooler exposed granite
	float high_mask = smoothstep(26.0, 58.0, wpos.y);
	col = mix(col, rock_slate * 1.15, high_mask * 0.48);

	// Gorge valley darkening for dramatic depth separation
	float valley_ao = smoothstep(-26.0, 4.0, wpos.y);
	col *= mix(0.62, 1.0, valley_ao);

	if (use_custom_mud) {
		vec3 w = pow(abs(wnorm), vec3(4.0));
		w /= (w.x + w.y + w.z + 0.0001);
		vec3 tx = texture(custom_mud, wpos.yz * 0.08).rgb;
		vec3 ty = texture(custom_mud, wpos.xz * 0.08).rgb;
		vec3 tz = texture(custom_mud, wpos.xy * 0.08).rgb;
		col = mix(col, tx * w.x + ty * w.y + tz * w.z, 0.45);
	}

	ALBEDO = col;
	ROUGHNESS = clamp(mix(0.88, 0.74, slope) + (n_fine - 0.5) * 0.14 - veg_mask * 0.05, 0.62, 0.98);
	SPECULAR = mix(0.22, 0.38, slope);
	METALLIC = 0.02;

	// Triplanar-style normal blend from procedural cliff rock normal map
	vec3 w = pow(abs(wnorm), vec3(3.0));
	w /= (w.x + w.y + w.z + 0.0001);
	vec3 nx = texture(rock_normal, wpos.yz * 0.11).rgb;
	vec3 ny = texture(rock_normal, wpos.xz * 0.09).rgb;
	vec3 nz = texture(rock_normal, wpos.xy * 0.11).rgb;
	NORMAL_MAP = normalize(nx * w.x + ny * w.y + nz * w.z);
	NORMAL_MAP_DEPTH = mix(0.45, 0.95, slope);
}
"""
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = terrain_shader
	terrain_mat.set_shader_parameter("rock_normal", cliff_norm_tex)
	var custom_mud: Texture2D = AssetLoader.load_texture("mud_albedo")
	if custom_mud != null:
		terrain_mat.set_shader_parameter("custom_mud", custom_mud)
		terrain_mat.set_shader_parameter("use_custom_mud", true)

	# 3. Gorge Valley River Water Shader (distant glacial/emerald mountain stream)
	var water_shader: Shader = Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec3 deep_col : source_color = vec3(0.05, 0.17, 0.21);
uniform vec3 sky_col : source_color = vec3(0.92, 0.66, 0.42);
void fragment() {
	float rip = sin(UV.x * 160.0 + TIME * 1.4) * cos(UV.y * 85.0 - TIME * 1.1);
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_col, sky_col, f * 0.68 + rip * 0.03);
	ROUGHNESS = 0.10;
	METALLIC = 0.72;
	SPECULAR = 0.95;
}
"""
	valley_water_mat = ShaderMaterial.new()
	valley_water_mat.shader = water_shader

	# 4. Automotive Fresnel Tinted Glass Shader
	var glass_shader: Shader = Shader.new()
	glass_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 tint_color : source_color = vec3(0.03, 0.05, 0.08);
uniform vec3 sky_reflect : source_color = vec3(0.95, 0.68, 0.42);
uniform float base_alpha = 0.74;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(tint_color, sky_reflect, fresnel * 0.78);
	METALLIC = mix(0.28, 0.96, fresnel);
	ROUGHNESS = 0.04;
	SPECULAR = 1.0;
	CLEARCOAT = 0.95;
	CLEARCOAT_ROUGHNESS = 0.04;
	ALPHA = clamp(base_alpha + fresnel * 0.28, 0.22, 0.97);
}
"""
	glass_dark_mat = ShaderMaterial.new()
	glass_dark_mat.shader = glass_shader
	glass_dark_mat.set_shader_parameter("base_alpha", 0.72)
	glass_dark_mat.set_shader_parameter("tint_color", Vector3(0.02, 0.04, 0.06))

	glass_windshield_mat = ShaderMaterial.new()
	glass_windshield_mat.shader = glass_shader
	glass_windshield_mat.set_shader_parameter("base_alpha", 0.24)
	glass_windshield_mat.set_shader_parameter("tint_color", Vector3(0.06, 0.11, 0.14))

	# 5. Additive Volumetric Headlight Beam Cone Shader
	var beam_shader: Shader = Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec3 beam_color : source_color = vec3(1.0, 0.90, 0.68);
uniform float intensity = 0.16;

void fragment() {
	float fresnel = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.7);
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float fade = along * along * smoothstep(0.0, 0.12, UV.y);
	float alpha = fresnel * fade * intensity;
	ALBEDO = beam_color * alpha * 1.4;
	ALPHA = alpha;
}
"""
	volumetric_beam_mat = ShaderMaterial.new()
	volumetric_beam_mat.shader = beam_shader
	volumetric_beam_mat.set_shader_parameter("beam_color", Vector3(1.0, 0.92, 0.72))
	volumetric_beam_mat.set_shader_parameter("intensity", 0.18)

	volumetric_beam_amber_mat = ShaderMaterial.new()
	volumetric_beam_amber_mat.shader = beam_shader
	volumetric_beam_amber_mat.set_shader_parameter("beam_color", Vector3(1.0, 0.76, 0.36))
	volumetric_beam_amber_mat.set_shader_parameter("intensity", 0.14)


func _make_pbr_std(
	albedo: Color,
	seed_val: int,
	freq: float,
	rough: float,
	metal: float,
	uv_scale: Vector3 = Vector3.ONE,
	bump: float = 2.5,
	triplanar: bool = false
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.albedo_texture = _make_noise_texture(
		seed_val, freq, false,
		albedo.darkened(0.14), albedo.lightened(0.10), 1.0, 128
	)
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(
		seed_val + 17, freq * 1.4, true,
		Color.BLACK, Color.WHITE, bump, 128
	)
	mat.normal_scale = 0.6
	mat.roughness = rough
	mat.metallic = metal
	mat.uv1_scale = uv_scale
	if triplanar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat


func _build_standard_materials() -> void:
	concrete_mat = _make_pbr_std(Color(0.66, 0.63, 0.58), 101, 0.06, 0.88, 0.02, Vector3(0.4, 0.4, 0.4), 3.4, true)
	var custom_conc: Texture2D = AssetLoader.load_texture("concrete_albedo")
	if custom_conc != null:
		concrete_mat.albedo_texture = custom_conc

	concrete_dark_mat = _make_pbr_std(Color(0.36, 0.34, 0.32), 107, 0.08, 0.90, 0.02, Vector3(0.5, 0.5, 0.5), 3.5, true)
	stone_parapet_mat = _make_pbr_std(Color(0.50, 0.46, 0.41), 109, 0.12, 0.92, 0.0, Vector3(0.6, 0.6, 0.6), 4.6, true)
	gravel_apron_mat = _make_pbr_std(Color(0.44, 0.38, 0.30), 113, 0.14, 0.94, 0.0, Vector3(0.35, 0.35, 0.35), 4.2, true)

	curb_yellow_mat = _make_pbr_std(Color(0.92, 0.70, 0.08), 131, 0.09, 0.72, 0.02, Vector3(1, 1, 1), 2.2)
	curb_black_mat = _make_pbr_std(Color(0.09, 0.09, 0.10), 137, 0.09, 0.80, 0.02, Vector3(1, 1, 1), 2.2)
	barrier_red_mat = _make_pbr_std(Color(0.78, 0.14, 0.12), 149, 0.09, 0.58, 0.06)
	barrier_white_mat = _make_pbr_std(Color(0.92, 0.90, 0.86), 151, 0.09, 0.62, 0.05)
	speed_breaker_yellow_mat = _make_pbr_std(Color(0.95, 0.74, 0.08), 163, 0.11, 0.70, 0.02)

	guardrail_steel_mat = _make_pbr_std(Color(0.70, 0.72, 0.74), 173, 0.12, 0.34, 0.84, Vector3(2, 1, 1), 1.8)
	chrome_mat = StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.94, 0.95, 0.96)
	chrome_mat.metallic = 0.98
	chrome_mat.roughness = 0.09
	chrome_mat.clearcoat_enabled = true
	chrome_mat.clearcoat = 0.9
	chrome_mat.clearcoat_roughness = 0.05

	dark_metal_mat = _make_pbr_std(Color(0.14, 0.15, 0.17), 181, 0.10, 0.44, 0.76, Vector3(1, 1, 1), 1.6)
	rust_metal_mat = _make_pbr_std(Color(0.42, 0.25, 0.16), 191, 0.12, 0.76, 0.48, Vector3(1, 1, 1), 3.0)

	rubber_mat = _make_pbr_std(Color(0.06, 0.06, 0.07), 211, 0.22, 0.90, 0.02, Vector3(4, 4, 4), 4.6)
	wood_mat = _make_pbr_std(Color(0.36, 0.22, 0.12), 223, 0.10, 0.84, 0.0, Vector3(1, 2, 1), 2.8)
	charpai_mat = _make_pbr_std(Color(0.66, 0.50, 0.28), 229, 0.25, 0.92, 0.0, Vector3(3, 3, 3), 4.0)

	bark_mat = _make_pbr_std(Color(0.29, 0.20, 0.12), 241, 0.16, 0.92, 0.0, Vector3(1, 2.0, 1), 4.8, true)
	bark_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP

	# Alpha-tested Deodar / Pine Foliage Card Materials (lush #1b3b1e - #2d5a27, sunlit wrap shading)
	pine_card_mat = StandardMaterial3D.new()
	pine_card_mat.albedo_color = Color(1.08, 1.12, 1.0)
	pine_card_mat.albedo_texture = _build_pine_branch_texture(0.0)
	pine_card_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pine_card_mat.alpha_scissor_threshold = 0.36
	pine_card_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pine_card_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	pine_card_mat.roughness = 0.72
	pine_card_mat.metallic = 0.0
	pine_card_mat.backlight_enabled = true
	pine_card_mat.backlight = Color(0.42, 0.62, 0.24)

	pine_card_alt_mat = StandardMaterial3D.new()
	pine_card_alt_mat.albedo_color = Color(1.12, 1.14, 1.0)
	pine_card_alt_mat.albedo_texture = _build_pine_branch_texture(1.0)
	pine_card_alt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pine_card_alt_mat.alpha_scissor_threshold = 0.36
	pine_card_alt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pine_card_alt_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	pine_card_alt_mat.roughness = 0.70
	pine_card_alt_mat.metallic = 0.0
	pine_card_alt_mat.backlight_enabled = true
	pine_card_alt_mat.backlight = Color(0.46, 0.66, 0.26)

	bush_mat = _make_pbr_std(Color(0.24, 0.38, 0.16), 263, 0.18, 0.84, 0.0, Vector3(2, 2, 2), 2.8)
	bougainvillea_mat = _make_pbr_std(Color(0.78, 0.16, 0.44), 269, 0.20, 0.76, 0.0, Vector3(2, 2, 2), 2.6)

	highway_green_sign_mat = _make_pbr_std(Color(0.05, 0.36, 0.18), 277, 0.08, 0.34, 0.18, Vector3(1, 1, 1), 0.6)
	toll_blue_mat = _make_pbr_std(Color(0.08, 0.28, 0.62), 281, 0.08, 0.34, 0.28, Vector3(1, 1, 1), 0.6)
	milestone_yellow_mat = _make_pbr_std(Color(0.92, 0.70, 0.08), 283, 0.10, 0.72, 0.0)
	milestone_green_mat = _make_pbr_std(Color(0.10, 0.48, 0.20), 293, 0.10, 0.72, 0.0)

	warm_bulb_mat = StandardMaterial3D.new()
	warm_bulb_mat.albedo_color = Color(1.0, 0.86, 0.56)
	warm_bulb_mat.emission_enabled = true
	warm_bulb_mat.emission = Color(1.0, 0.72, 0.30)
	warm_bulb_mat.emission_energy_multiplier = 3.6

	street_lamp_mat = StandardMaterial3D.new()
	street_lamp_mat.albedo_color = Color(1.0, 0.92, 0.76)
	street_lamp_mat.emission_enabled = true
	street_lamp_mat.emission = Color(1.0, 0.80, 0.42)
	street_lamp_mat.emission_energy_multiplier = 2.8

	mirror_mat_left = StandardMaterial3D.new()
	mirror_mat_left.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat_left.albedo_color = Color(0.55, 0.58, 0.62)

	mirror_mat_right = StandardMaterial3D.new()
	mirror_mat_right.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat_right.albedo_color = Color(0.55, 0.58, 0.62)

	# Soft radial contact shadow AO quad material
	contact_ao_mat = StandardMaterial3D.new()
	contact_ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contact_ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	contact_ao_mat.albedo_texture = _build_contact_ao_texture()
	contact_ao_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	contact_ao_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Soft sunlit tire dust / mist particle material
	dust_particle_mat = StandardMaterial3D.new()
	dust_particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	dust_particle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_particle_mat.vertex_color_use_as_albedo = true
	dust_particle_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust_particle_mat.albedo_texture = _build_contact_ao_texture()
	dust_particle_mat.albedo_color = Color(0.86, 0.72, 0.56, 0.46)
	dust_particle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var wall_colors: Array[Color] = [
		Color(0.84, 0.74, 0.58),
		Color(0.82, 0.56, 0.34),
		Color(0.76, 0.40, 0.32),
		Color(0.48, 0.68, 0.74),
		Color(0.86, 0.72, 0.32),
		Color(0.56, 0.70, 0.56),
	]
	for i: int in range(wall_colors.size()):
		shop_wall_mats.append(_make_pbr_std(wall_colors[i], 300 + i * 11, 0.08, 0.88, 0.0, Vector3(0.5, 0.5, 0.5), 2.8, true))

	var awn_colors: Array[Color] = [
		Color(0.14, 0.36, 0.64),
		Color(0.68, 0.18, 0.16),
		Color(0.14, 0.46, 0.28),
		Color(0.82, 0.46, 0.10),
	]
	for i: int in range(awn_colors.size()):
		awning_mats.append(_make_pbr_std(awn_colors[i], 400 + i * 13, 0.12, 0.56, 0.32, Vector3(0.45, 0.45, 0.45), 1.8, true))


func make_emissive(color: Color, energy: float = 2.5, base: Color = Color(-1, -1, -1)) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = base if base.r >= 0.0 else color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.18
	return mat


func make_painted_metal(color: Color, rough: float = 0.22, metal: float = 0.62, grime: float = 0.0) -> StandardMaterial3D:
	# High-gloss automotive clear-coat paint with subtle metallic flake micro-normal
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color.darkened(grime * 0.18)
	mat.roughness = clampf(rough + grime * 0.28, 0.12, 0.85)
	mat.metallic = clampf(metal - grime * 0.32, 0.08, 0.92)
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.85
	mat.clearcoat_roughness = 0.12
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(511, 0.42, true, Color.BLACK, Color.WHITE, 0.75, 128)
	mat.normal_scale = 0.14
	return mat


func make_vehicle_grime_paint(color: Color, metal: float = 0.58) -> ShaderMaterial:
	# Custom clear-coat automotive paint shader with metallic flake shimmer & bottom road grime
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.70, 0.12, 0.12);
uniform vec3 mud_color : source_color = vec3(0.34, 0.26, 0.18);
uniform float metallic_val = 0.58;
uniform float flake_scale = 42.0;

varying vec3 local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float base_y = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
	local_pos = vec3(VERTEX.x, wpos.y - base_y, VERTEX.z);
}

void fragment() {
	// Fine metallic paint flake glint
	float flake = hash21(floor(UV * flake_scale));
	vec3 paint = base_color * (0.94 + flake * 0.12);

	// Bottom chassis weathered Indian highway dust/mud splash gradient
	float noise_edge = hash21(floor(UV * 18.0)) * 0.22;
	float grime = smoothstep(1.38 + noise_edge, 0.72, local_pos.y);
	paint = mix(paint, mud_color, grime * 0.52);

	ALBEDO = paint;
	METALLIC = mix(metallic_val, 0.08, grime * 0.75);
	ROUGHNESS = mix(0.22, 0.76, grime * 0.85);
	CLEARCOAT = mix(0.88, 0.18, grime * 0.85);
	CLEARCOAT_ROUGHNESS = mix(0.11, 0.52, grime);
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("base_color", Vector3(color.r, color.g, color.b))
	sm.set_shader_parameter("metallic_val", metal)
	return sm


func make_contact_ao_quad(width: float, length: float, y_offset: float = 0.03) -> MeshInstance3D:
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(width, length)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = contact_ao_mat
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = Vector3(0.0, y_offset, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 180.0
	return mi


func make_headlight_beam_cone(length: float = 16.0, radius: float = 2.6, amber: bool = false) -> MeshInstance3D:
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = radius
	cyl.height = length
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = volumetric_beam_amber_mat if amber else volumetric_beam_mat
	# Local -Z forward tilt when mounted under headlight facing +Z
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = Vector3(0.0, 0.0, length * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 180.0
	return mi
