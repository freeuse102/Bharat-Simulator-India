extends Node

# Layered procedural + plug-and-play audio manager for Bharat Simulator India.
# Loads custom .ogg/.wav files from res://assets/audio/ automatically if present;
# otherwise synthesizes realistic heavy diesel engine rumble, turbo whine,
# air-brake hiss, reverse beeper, indicator clicks, Indian multi-tone bus horn,
# wind, and asphalt tire rolling noise via AudioStreamGenerator.

const MIX_RATE: float = 22050.0
const BUFFER_LENGTH: float = 0.12

var muted: bool = false

# Optional custom file players
var _engine_idle_player: AudioStreamPlayer
var _engine_rpm_player: AudioStreamPlayer
var _turbo_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _tires_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _air_brake_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _reverse_player: AudioStreamPlayer
var _indicator_player: AudioStreamPlayer

# Procedural stream generator fallback
var _proc_player: AudioStreamPlayer
var _proc_playback: AudioStreamGeneratorPlayback

var _use_custom_engine: bool = false
var _use_custom_horn: bool = false
var _use_custom_brake: bool = false
var _use_custom_reverse: bool = false
var _use_custom_indicator: bool = false
var _use_custom_wind: bool = false
var _use_custom_tires: bool = false

# Synthesis state
var _engine_phase: float = 0.0
var _turbo_phase: float = 0.0
var _horn_phase_a: float = 0.0
var _horn_phase_b: float = 0.0
var _horn_phase_c: float = 0.0
var _reverse_phase: float = 0.0
var _noise_lp: float = 0.0
var _noise_lp2: float = 0.0
var _wind_lp: float = 0.0
var _rng_state: int = 123456789

var _brake_hiss_env: float = 0.0
var _crash_env: float = 0.0
var _crash_thud_phase: float = 0.0
var _indicator_click_env: float = 0.0
var _indicator_click_pitch: float = 950.0
var _horn_time: float = 0.0
var _horn_active: bool = false
var _reverse_timer: float = 0.0
var _reverse_active: bool = false

var _smooth_rpm: float = 650.0
var _smooth_throttle: float = 0.0
var _smooth_speed: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_custom_streams()
	_setup_procedural_generator()


func _exit_tree() -> void:
	_proc_playback = null
	if _proc_player != null:
		_proc_player.stop()
		_proc_player.stream = null


func _setup_custom_streams() -> void:
	var s_idle: AudioStream = AssetLoader.load_audio("engine_idle")
	var s_rpm: AudioStream = AssetLoader.load_audio("engine_rpm")
	if s_idle != null or s_rpm != null:
		_use_custom_engine = true
		if s_idle != null:
			_engine_idle_player = _make_player(s_idle, -6.0, true)
			_engine_idle_player.play()
		if s_rpm != null:
			_engine_rpm_player = _make_player(s_rpm, -10.0, true)
			_engine_rpm_player.play()

	var s_turbo: AudioStream = AssetLoader.load_audio("turbo")
	if s_turbo != null:
		_turbo_player = _make_player(s_turbo, -18.0, true)
		_turbo_player.play()

	var s_wind: AudioStream = AssetLoader.load_audio("wind")
	if s_wind != null:
		_use_custom_wind = true
		_wind_player = _make_player(s_wind, -24.0, true)
		_wind_player.play()

	var s_tires: AudioStream = AssetLoader.load_audio("tires")
	if s_tires != null:
		_use_custom_tires = true
		_tires_player = _make_player(s_tires, -24.0, true)
		_tires_player.play()

	var s_amb: AudioStream = AssetLoader.load_audio("ambience")
	if s_amb != null:
		_ambience_player = _make_player(s_amb, -16.0, true)
		_ambience_player.play()

	var s_brake: AudioStream = AssetLoader.load_audio("air_brake")
	if s_brake != null:
		_use_custom_brake = true
		_air_brake_player = _make_player(s_brake, -4.0, false)

	var s_horn: AudioStream = AssetLoader.load_audio("horn")
	if s_horn != null:
		_use_custom_horn = true
		_horn_player = _make_player(s_horn, -2.0, false)

	var s_rev: AudioStream = AssetLoader.load_audio("reverse_beep")
	if s_rev != null:
		_use_custom_reverse = true
		_reverse_player = _make_player(s_rev, -6.0, true)

	var s_ind: AudioStream = AssetLoader.load_audio("indicator_tick")
	if s_ind != null:
		_use_custom_indicator = true
		_indicator_player = _make_player(s_ind, -10.0, false)


func _make_player(stream: AudioStream, vol_db: float, auto_loop: bool) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = vol_db
	if auto_loop and stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	add_child(p)
	return p


func _setup_procedural_generator() -> void:
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = BUFFER_LENGTH
	_proc_player = AudioStreamPlayer.new()
	_proc_player.stream = gen
	_proc_player.volume_db = -3.0
	add_child(_proc_player)
	_proc_player.play()
	var pb: AudioStreamPlayback = _proc_player.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		_proc_playback = pb as AudioStreamGeneratorPlayback


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)


func play_air_brake(intensity: float = 0.8) -> void:
	if muted:
		return
	if _use_custom_brake and _air_brake_player != null:
		_air_brake_player.volume_db = linear_to_db(clampf(intensity, 0.2, 1.0))
		_air_brake_player.play()
	else:
		_brake_hiss_env = clampf(maxf(_brake_hiss_env, intensity), 0.0, 1.0)


func play_crash_impact(intensity: float = 0.8) -> void:
	if muted:
		return
	_crash_env = clampf(maxf(_crash_env, intensity), 0.0, 1.0)
	_crash_thud_phase = 0.0


func play_indicator_click(high_tone: bool) -> void:
	if muted:
		return
	if _use_custom_indicator and _indicator_player != null:
		_indicator_player.pitch_scale = 1.08 if high_tone else 0.90
		_indicator_player.play()
	else:
		_indicator_click_env = 0.95
		_indicator_click_pitch = 1120.0 if high_tone else 820.0


func set_horn_active(active: bool) -> void:
	if _horn_active == active:
		return
	_horn_active = active
	if active:
		_horn_time = 0.0
		if _use_custom_horn and _horn_player != null and not muted:
			_horn_player.play()
	else:
		if _use_custom_horn and _horn_player != null:
			_horn_player.stop()


func _process(delta: float) -> void:
	if GameState.paused or muted:
		_smooth_throttle = lerpf(_smooth_throttle, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		return

	_smooth_rpm = lerpf(_smooth_rpm, GameState.bus_rpm, clampf(delta * 8.0, 0.0, 1.0))
	_smooth_throttle = lerpf(_smooth_throttle, GameState.bus_throttle, clampf(delta * 7.0, 0.0, 1.0))
	_smooth_speed = lerpf(_smooth_speed, absf(GameState.bus_speed_kmh), clampf(delta * 6.0, 0.0, 1.0))
	_reverse_active = (GameState.bus_gear == GameState.Gear.REVERSE and absf(GameState.bus_speed_kmh) > 0.4)

	_update_custom_players()
	_fill_procedural_buffer()


func _update_custom_players() -> void:
	var rpm_norm: float = clampf((_smooth_rpm - 600.0) / 1900.0, 0.0, 1.0)
	var spd_norm: float = clampf(_smooth_speed / 100.0, 0.0, 1.0)

	if _engine_idle_player != null:
		_engine_idle_player.pitch_scale = 0.92 + rpm_norm * 0.42
		_engine_idle_player.volume_db = -6.0 - rpm_norm * 4.0
	if _engine_rpm_player != null:
		_engine_rpm_player.pitch_scale = 0.65 + rpm_norm * 1.15
		_engine_rpm_player.volume_db = lerpf(-18.0, -3.0, clampf(rpm_norm * 0.7 + _smooth_throttle * 0.5, 0.0, 1.0))
	if _turbo_player != null:
		_turbo_player.pitch_scale = 0.7 + rpm_norm * 1.3
		_turbo_player.volume_db = lerpf(-34.0, -14.0, rpm_norm * _smooth_throttle)
	if _wind_player != null:
		_wind_player.volume_db = lerpf(-38.0, -10.0, spd_norm * spd_norm)
	if _tires_player != null:
		_tires_player.volume_db = lerpf(-38.0, -12.0, spd_norm)
		_tires_player.pitch_scale = 0.75 + spd_norm * 0.65
	if _use_custom_reverse and _reverse_player != null:
		if _reverse_active and not _reverse_player.playing:
			_reverse_player.play()
		elif not _reverse_active and _reverse_player.playing:
			_reverse_player.stop()


func _next_noise() -> float:
	_rng_state = (_rng_state * 1664525 + 1013904223) & 0x7fffffff
	return (float(_rng_state) / 1073741824.0) - 1.0


func _fill_procedural_buffer() -> void:
	if _proc_playback == null:
		if _proc_player != null:
			var pb: AudioStreamPlayback = _proc_player.get_stream_playback()
			if pb is AudioStreamGeneratorPlayback:
				_proc_playback = pb as AudioStreamGeneratorPlayback
		if _proc_playback == null:
			return

	var avail: int = _proc_playback.get_frames_available()
	if avail <= 0:
		return

	var frames: int = mini(avail, 1024)
	var inv_sr: float = 1.0 / MIX_RATE
	var rpm_norm: float = clampf((_smooth_rpm - 600.0) / 1900.0, 0.0, 1.0)
	var spd_norm: float = clampf(_smooth_speed / 105.0, 0.0, 1.0)

	# Heavy 6-cylinder diesel firing rate: 3 firings per crank rev
	var fire_freq: float = (_smooth_rpm / 60.0) * 3.0
	var turbo_freq: float = 950.0 + rpm_norm * 2400.0

	var packed: PackedVector2Array = PackedVector2Array()
	packed.resize(frames)

	for i: int in range(frames):
		var sample: float = 0.0
		var raw_n: float = _next_noise()

		# 1. Diesel engine rumble + combustion clatter
		if not _use_custom_engine:
			_engine_phase += fire_freq * inv_sr
			if _engine_phase >= 1.0:
				_engine_phase -= 1.0
			var p: float = _engine_phase * TAU
			var sub_throb: float = sin(p * 0.5) * 0.45 + sin(p) * 0.52 + sin(p * 2.0) * 0.24
			var saw_edge: float = (_engine_phase * 2.0 - 1.0) * 0.22
			var clatter_lp: float = lerpf(_noise_lp, raw_n, 0.14 + _smooth_throttle * 0.18)
			_noise_lp = clatter_lp
			var diesel_env: float = 0.65 + 0.35 * sin(p)
			var eng_sig: float = (sub_throb + saw_edge + clatter_lp * 0.32 * diesel_env)
			var eng_gain: float = 0.14 + rpm_norm * 0.09 + _smooth_throttle * 0.11
			sample += eng_sig * eng_gain

			# Subtle turbo whistle under throttle load
			_turbo_phase += turbo_freq * inv_sr
			if _turbo_phase >= 1.0:
				_turbo_phase -= 1.0
			var turbo_gain: float = rpm_norm * _smooth_throttle * 0.032
			sample += sin(_turbo_phase * TAU) * turbo_gain

		# 2. Highway wind & tire rolling noise
		if not _use_custom_wind or not _use_custom_tires:
			_wind_lp = lerpf(_wind_lp, raw_n, 0.05 + spd_norm * 0.09)
			var road_gain: float = spd_norm * 0.12
			sample += _wind_lp * road_gain
			if not _use_custom_tires:
				_noise_lp2 = lerpf(_noise_lp2, raw_n, 0.26)
				sample += _noise_lp2 * spd_norm * 0.035

		# 3. Pneumatic air-brake hiss
		if _brake_hiss_env > 0.002:
			var hp: float = raw_n - _wind_lp
			sample += hp * _brake_hiss_env * 0.22
			_brake_hiss_env *= 0.99972

		# 3b. Metallic crash / guardrail scrape impact
		if _crash_env > 0.003:
			_crash_thud_phase = fmod(_crash_thud_phase + 72.0 * inv_sr, 1.0)
			var thud: float = sin(_crash_thud_phase * TAU) * 0.65
			var metal_ring: float = sin(_crash_thud_phase * TAU * 7.3) * 0.28 + raw_n * 0.72
			sample += (thud + metal_ring * 0.68) * _crash_env * 0.36
			_crash_env *= 0.99935

		# 4. Indicator relay click-clack
		if _indicator_click_env > 0.002:
			var click: float = sin(_horn_time * _indicator_click_pitch * TAU) * 0.5 + raw_n * 0.5
			sample += click * _indicator_click_env * 0.14
			_indicator_click_env *= 0.9935

		# 5. Authentic Indian multi-tone musical air horn (3-pipe brass chord)
		if _horn_active and not _use_custom_horn:
			_horn_time += inv_sr
			var step_t: float = fmod(_horn_time, 0.68)
			var fa: float = 349.23 # F4
			var fb: float = 440.00 # A4
			var fc: float = 523.25 # C5
			if step_t < 0.16:
				fb = 440.00
				fc = 523.25
			elif step_t < 0.34:
				fa = 392.00 # G4
				fb = 493.88 # B4
				fc = 587.33 # D5
			else:
				fa = 349.23
				fb = 440.00
				fc = 523.25
			_horn_phase_a = fmod(_horn_phase_a + fa * inv_sr, 1.0)
			_horn_phase_b = fmod(_horn_phase_b + fb * inv_sr, 1.0)
			_horn_phase_c = fmod(_horn_phase_c + fc * inv_sr, 1.0)
			var ha: float = sin(_horn_phase_a * TAU) + 0.35 * sin(_horn_phase_a * TAU * 2.0) + 0.18 * sin(_horn_phase_a * TAU * 3.0)
			var hb: float = sin(_horn_phase_b * TAU) + 0.35 * sin(_horn_phase_b * TAU * 2.0) + 0.15 * sin(_horn_phase_b * TAU * 3.0)
			var hc: float = sin(_horn_phase_c * TAU) + 0.30 * sin(_horn_phase_c * TAU * 2.0)
			sample += (ha * 0.40 + hb * 0.34 + hc * 0.28) * 0.18
		else:
			_horn_time += inv_sr

		# 6. Reverse warning beeper
		if _reverse_active and not _use_custom_reverse:
			_reverse_timer = fmod(_reverse_timer + inv_sr, 0.72)
			if _reverse_timer < 0.28:
				_reverse_phase = fmod(_reverse_phase + 1120.0 * inv_sr, 1.0)
				sample += sin(_reverse_phase * TAU) * 0.085

		sample = clampf(sample, -0.92, 0.92)
		packed[i] = Vector2(sample, sample)

	_proc_playback.push_buffer(packed)
