class_name PBRMaterialLibrary
extends RefCounted

# Cached procedural PBR material library for Bharat Simulator India.
# Uses noise-driven StandardMaterial3D textures (with compact 256px VRAM budget)
# and custom spatial ShaderMaterials for worn Indian asphalt, triplanar dusty
# terrain, and Fresnel automotive glass. Supports plug-and-play texture overrides
# from res://assets/textures/.

var asphalt_mat: ShaderMaterial
var terrain_mat: ShaderMaterial
var glass_dark_mat: ShaderMaterial
var glass_windshield_mat: ShaderMaterial
var mirror_mat_left: StandardMaterial3D
var mirror_mat_right: StandardMaterial3D

var concrete_mat: StandardMaterial3D
var concrete_dark_mat: StandardMaterial3D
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
var foliage_banyan_mat: StandardMaterial3D
var foliage_neem_mat: StandardMaterial3D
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
	var key: String = "%d_%.3f_%s_%s_%s" % [seed_val, freq, str(as_normal), color_a.to_html(), color_b.to_html()]
	if _noise_tex_cache.has(key):
		return _noise_tex_cache[key] as NoiseTexture2D

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 3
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


func _build_shaders() -> void:
	# 1. Worn Indian 4-lane Highway Asphalt Shader
	# UV.x runs across road width (-9.0..+9.0 mapped to 0..1), UV.y runs along length
	var asphalt_shader: Shader = Shader.new()
	asphalt_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_asphalt : source_color = vec3(0.115, 0.112, 0.110);
uniform vec3 worn_asphalt : source_color = vec3(0.175, 0.168, 0.160);
uniform vec3 dust_color : source_color = vec3(0.46, 0.36, 0.26);
uniform vec3 white_paint : source_color = vec3(0.86, 0.85, 0.81);
uniform vec3 yellow_paint : source_color = vec3(0.88, 0.65, 0.12);
uniform float road_width = 18.0;
uniform float dash_cycle = 8.0;
uniform float shoulder_width = 1.6;
uniform bool has_center_median_paint = true;
uniform sampler2D custom_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_custom_albedo = false;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.07;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x_m = (UV.x - 0.5) * road_width;
	float y_m = UV.y;

	float macro = fbm(vec2(x_m * 0.25, y_m * 0.12));
	float fine = vnoise(vec2(x_m * 6.5, y_m * 6.5));
	float grain = vnoise(vec2(x_m * 18.0, y_m * 18.0));

	vec3 col = mix(base_asphalt, worn_asphalt, macro * 0.72 + fine * 0.28);
	if (use_custom_albedo) {
		col = mix(col, texture(custom_albedo, vec2(x_m * 0.35, y_m * 0.35)).rgb, 0.65);
	}

	// Darkened rubber tire tracks in each of the 4 lanes
	float d_l1 = abs(abs(x_m) - 2.95);
	float d_l2 = abs(abs(x_m) - 6.45);
	float track = exp(-d_l1 * d_l1 * 3.8) + exp(-d_l2 * d_l2 * 3.8);
	col *= (1.0 - track * 0.17);

	// Dusty Indian shoulder buildup near outer edges
	float edge_dist = (road_width * 0.5) - abs(x_m);
	float dust_mask = smoothstep(shoulder_width + 1.2, 0.0, edge_dist);
	float dust_noise = smoothstep(0.25, 0.75, macro * 0.7 + fine * 0.3);
	col = mix(col, dust_color, dust_mask * (0.35 + 0.45 * dust_noise));

	// Road markings
	float wear = smoothstep(0.18, 0.85, macro * 0.65 + fine * 0.35);
	float paint_alpha = 0.0;
	vec3 paint_col = white_paint;

	// Outer solid white edge lines at +-7.9m
	float outer_line = smoothstep(0.10, 0.04, abs(abs(x_m) - 7.9));
	if (outer_line > 0.01) {
		paint_alpha = max(paint_alpha, outer_line * (0.80 + 0.15 * wear));
		paint_col = white_paint;
	}

	// Lane divider dashed white lines at +-4.65m
	float lane_line = smoothstep(0.09, 0.035, abs(abs(x_m) - 4.65));
	float dash = step(fract(y_m / dash_cycle), 0.42);
	if (lane_line * dash > 0.01) {
		paint_alpha = max(paint_alpha, lane_line * dash * (0.78 + 0.16 * wear));
		paint_col = white_paint;
	}

	// Double yellow median edge lines at +-1.15m
	if (has_center_median_paint) {
		float med_line = smoothstep(0.095, 0.04, abs(abs(x_m) - 1.15));
		if (med_line > 0.01) {
			paint_alpha = max(paint_alpha, med_line * (0.82 + 0.14 * wear));
			paint_col = yellow_paint;
		}
	}

	col = mix(col, paint_col, clamp(paint_alpha, 0.0, 0.92));

	ALBEDO = col;
	float rough = clamp(0.76 - track * 0.14 + (grain - 0.5) * 0.18 + dust_mask * 0.18, 0.38, 0.96);
	ROUGHNESS = rough;
	SPECULAR = mix(0.45, 0.25, dust_mask);
	METALLIC = 0.02;

	// Micro aggregate normal perturbation
	float n_dx = (vnoise(vec2(x_m * 16.0 + 0.2, y_m * 16.0)) - grain) * 0.42;
	float n_dy = (vnoise(vec2(x_m * 16.0, y_m * 16.0 + 0.2)) - grain) * 0.42;
	NORMAL_MAP = normalize(vec3(n_dx, n_dy, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.55;
}
"""
	asphalt_mat = ShaderMaterial.new()
	asphalt_mat.shader = asphalt_shader
	var custom_asphalt: Texture2D = AssetLoader.load_texture("asphalt_albedo")
	if custom_asphalt != null:
		asphalt_mat.set_shader_parameter("custom_albedo", custom_asphalt)
		asphalt_mat.set_shader_parameter("use_custom_albedo", true)

	# 2. Triplanar Dusty Indian Soil / Gravel / Dry Grass Terrain Shader
	var terrain_shader: Shader = Shader.new()
	terrain_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 soil_color : source_color = vec3(0.45, 0.32, 0.21);
uniform vec3 dust_color : source_color = vec3(0.56, 0.44, 0.31);
uniform vec3 dry_grass : source_color = vec3(0.32, 0.35, 0.17);
uniform vec3 rock_color : source_color = vec3(0.36, 0.33, 0.30);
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
	vec3 w = abs(n);
	w = pow(w, vec3(4.0));
	w /= (w.x + w.y + w.z + 0.0001);
	float nx = vnoise(p.yz * scale);
	float ny = vnoise(p.xz * scale);
	float nz = vnoise(p.xy * scale);
	return nx * w.x + ny * w.y + nz * w.z;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n_macro = tri_noise(wpos, wnorm, 0.055);
	float n_mid = tri_noise(wpos, wnorm, 0.28);
	float n_fine = tri_noise(wpos, wnorm, 1.6);

	vec3 col = mix(soil_color, dust_color, smoothstep(0.25, 0.78, n_macro));
	float grass_mask = smoothstep(0.42, 0.78, n_mid * 0.6 + n_macro * 0.4) * smoothstep(0.65, 0.92, abs(wnorm.y));
	col = mix(col, dry_grass, grass_mask * 0.68);
	float slope_mask = smoothstep(0.88, 0.52, abs(wnorm.y));
	col = mix(col, rock_color, slope_mask * 0.75);
	col *= (0.86 + n_fine * 0.24);

	if (use_custom_mud) {
		vec3 w = pow(abs(wnorm), vec3(4.0));
		w /= (w.x + w.y + w.z + 0.0001);
		vec3 tx = texture(custom_mud, wpos.yz * 0.12).rgb;
		vec3 ty = texture(custom_mud, wpos.xz * 0.12).rgb;
		vec3 tz = texture(custom_mud, wpos.xy * 0.12).rgb;
		col = mix(col, tx * w.x + ty * w.y + tz * w.z, 0.6);
	}

	ALBEDO = col;
	ROUGHNESS = clamp(0.88 + (n_fine - 0.5) * 0.12, 0.72, 0.98);
	SPECULAR = 0.18;
	METALLIC = 0.0;
}
"""
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = terrain_shader
	var custom_mud: Texture2D = AssetLoader.load_texture("mud_albedo")
	if custom_mud != null:
		terrain_mat.set_shader_parameter("custom_mud", custom_mud)
		terrain_mat.set_shader_parameter("use_custom_mud", true)

	# 3. Automotive Fresnel Tinted Glass Shader
	var glass_shader: Shader = Shader.new()
	glass_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 tint_color : source_color = vec3(0.05, 0.09, 0.12);
uniform vec3 sky_reflect : source_color = vec3(0.82, 0.66, 0.48);
uniform float base_alpha = 0.68;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.2);
	ALBEDO = mix(tint_color, sky_reflect, fresnel * 0.72);
	METALLIC = mix(0.25, 0.92, fresnel);
	ROUGHNESS = 0.06;
	SPECULAR = 0.95;
	ALPHA = clamp(base_alpha + fresnel * 0.30, 0.25, 0.96);
}
"""
	glass_dark_mat = ShaderMaterial.new()
	glass_dark_mat.shader = glass_shader
	glass_dark_mat.set_shader_parameter("base_alpha", 0.78)
	glass_dark_mat.set_shader_parameter("tint_color", Vector3(0.03, 0.05, 0.07))

	glass_windshield_mat = ShaderMaterial.new()
	glass_windshield_mat.shader = glass_shader
	glass_windshield_mat.set_shader_parameter("base_alpha", 0.28)
	glass_windshield_mat.set_shader_parameter("tint_color", Vector3(0.08, 0.13, 0.16))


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
	mat.normal_scale = 0.55
	mat.roughness = rough
	mat.metallic = metal
	mat.uv1_scale = uv_scale
	if triplanar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat


func _build_standard_materials() -> void:
	concrete_mat = _make_pbr_std(Color(0.68, 0.65, 0.60), 101, 0.06, 0.88, 0.02, Vector3(0.4, 0.4, 0.4), 3.0, true)
	var custom_conc: Texture2D = AssetLoader.load_texture("concrete_albedo")
	if custom_conc != null:
		concrete_mat.albedo_texture = custom_conc

	concrete_dark_mat = _make_pbr_std(Color(0.38, 0.36, 0.34), 107, 0.08, 0.90, 0.02, Vector3(0.5, 0.5, 0.5), 3.2, true)
	gravel_apron_mat = _make_pbr_std(Color(0.46, 0.40, 0.32), 113, 0.14, 0.94, 0.0, Vector3(0.35, 0.35, 0.35), 4.0, true)

	curb_yellow_mat = _make_pbr_std(Color(0.90, 0.68, 0.10), 131, 0.09, 0.78, 0.02, Vector3(1, 1, 1), 2.0)
	curb_black_mat = _make_pbr_std(Color(0.11, 0.11, 0.12), 137, 0.09, 0.82, 0.02, Vector3(1, 1, 1), 2.0)
	barrier_red_mat = _make_pbr_std(Color(0.76, 0.14, 0.12), 149, 0.09, 0.62, 0.05)
	barrier_white_mat = _make_pbr_std(Color(0.90, 0.88, 0.84), 151, 0.09, 0.65, 0.05)
	speed_breaker_yellow_mat = _make_pbr_std(Color(0.95, 0.74, 0.08), 163, 0.11, 0.72, 0.02)

	guardrail_steel_mat = _make_pbr_std(Color(0.68, 0.70, 0.72), 173, 0.12, 0.38, 0.82, Vector3(2, 1, 1), 1.6)
	chrome_mat = StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.92, 0.93, 0.95)
	chrome_mat.metallic = 0.96
	chrome_mat.roughness = 0.12

	dark_metal_mat = _make_pbr_std(Color(0.16, 0.17, 0.19), 181, 0.10, 0.48, 0.72, Vector3(1, 1, 1), 1.5)
	rust_metal_mat = _make_pbr_std(Color(0.42, 0.25, 0.16), 191, 0.12, 0.76, 0.48, Vector3(1, 1, 1), 3.0)

	rubber_mat = _make_pbr_std(Color(0.08, 0.08, 0.09), 211, 0.18, 0.92, 0.0, Vector3(3, 3, 3), 3.5)
	wood_mat = _make_pbr_std(Color(0.36, 0.22, 0.12), 223, 0.10, 0.84, 0.0, Vector3(1, 2, 1), 2.8)
	charpai_mat = _make_pbr_std(Color(0.66, 0.50, 0.28), 229, 0.25, 0.92, 0.0, Vector3(3, 3, 3), 4.0)

	bark_mat = _make_pbr_std(Color(0.28, 0.21, 0.15), 241, 0.14, 0.94, 0.0, Vector3(1, 2, 1), 4.5, true)
	foliage_banyan_mat = _make_pbr_std(Color(0.17, 0.30, 0.11), 251, 0.16, 0.82, 0.0, Vector3(1.5, 1.5, 1.5), 3.0)
	foliage_banyan_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage_neem_mat = _make_pbr_std(Color(0.23, 0.38, 0.14), 257, 0.16, 0.78, 0.0, Vector3(1.5, 1.5, 1.5), 2.8)
	foliage_neem_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bush_mat = _make_pbr_std(Color(0.26, 0.34, 0.15), 263, 0.18, 0.86, 0.0, Vector3(2, 2, 2), 2.6)
	bougainvillea_mat = _make_pbr_std(Color(0.76, 0.14, 0.42), 269, 0.20, 0.76, 0.0, Vector3(2, 2, 2), 2.4)

	highway_green_sign_mat = _make_pbr_std(Color(0.05, 0.36, 0.18), 277, 0.08, 0.36, 0.18, Vector3(1, 1, 1), 0.6)
	toll_blue_mat = _make_pbr_std(Color(0.08, 0.28, 0.62), 281, 0.08, 0.35, 0.28, Vector3(1, 1, 1), 0.6)
	milestone_yellow_mat = _make_pbr_std(Color(0.92, 0.70, 0.08), 283, 0.10, 0.72, 0.0)
	milestone_green_mat = _make_pbr_std(Color(0.10, 0.48, 0.20), 293, 0.10, 0.72, 0.0)

	warm_bulb_mat = StandardMaterial3D.new()
	warm_bulb_mat.albedo_color = Color(1.0, 0.86, 0.56)
	warm_bulb_mat.emission_enabled = true
	warm_bulb_mat.emission = Color(1.0, 0.72, 0.30)
	warm_bulb_mat.emission_energy_multiplier = 3.2

	street_lamp_mat = StandardMaterial3D.new()
	street_lamp_mat.albedo_color = Color(1.0, 0.92, 0.76)
	street_lamp_mat.emission_enabled = true
	street_lamp_mat.emission = Color(1.0, 0.82, 0.48)
	street_lamp_mat.emission_energy_multiplier = 2.6

	mirror_mat_left = StandardMaterial3D.new()
	mirror_mat_left.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat_left.albedo_color = Color(0.55, 0.58, 0.62)

	mirror_mat_right = StandardMaterial3D.new()
	mirror_mat_right.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat_right.albedo_color = Color(0.55, 0.58, 0.62)

	# Authentic Indian town stucco palette
	var wall_colors: Array[Color] = [
		Color(0.84, 0.74, 0.58), # Warm sandstone cream
		Color(0.82, 0.56, 0.34), # Terracotta ochre
		Color(0.76, 0.40, 0.32), # Jaipur rose-brick
		Color(0.48, 0.68, 0.74), # Rajasthani pastel blue
		Color(0.86, 0.72, 0.32), # Marigold yellow
		Color(0.56, 0.70, 0.56), # Mint limewash
	]
	for i: int in range(wall_colors.size()):
		shop_wall_mats.append(_make_pbr_std(wall_colors[i], 300 + i * 11, 0.08, 0.88, 0.0, Vector3(0.5, 0.5, 0.5), 2.8, true))

	var awn_colors: Array[Color] = [
		Color(0.14, 0.36, 0.64), # Blue tarpaulin/sheet
		Color(0.68, 0.18, 0.16), # Red tin awning
		Color(0.14, 0.46, 0.28), # Green sheet
		Color(0.82, 0.46, 0.10), # Saffron orange
	]
	for i: int in range(awn_colors.size()):
		awning_mats.append(_make_pbr_std(awn_colors[i], 400 + i * 13, 0.16, 0.56, 0.38, Vector3(4, 1, 1), 2.5))


func make_emissive(color: Color, energy: float = 2.5, base: Color = Color(-1, -1, -1)) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = base if base.r >= 0.0 else color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.22
	return mat


func make_painted_metal(color: Color, rough: float = 0.24, metal: float = 0.58) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.72
	mat.clearcoat_roughness = 0.14
	return mat
